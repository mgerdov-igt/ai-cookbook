"""Offline tests for jira.py's history, draft-plan, apply, fixversion, comment --once and
open_tool, against an in-memory fake Jira (no network):
    python3 -m unittest discover -s <scripts dir> -p "test_*.py" """
import contextlib
import copy
import io
import json
import os
import re
import sys
import tempfile
import unittest
import urllib.parse
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jira  # noqa: E402

ME = "ME"
FIELDS = [{"id": "summary", "name": "Summary"}, {"id": "status", "name": "Status"},
          {"id": "assignee", "name": "Assignee"}, {"id": "fixVersions", "name": "Fix Version/s"},
          {"id": "customfield_ac", "name": "Acceptance Criteria"}, {"id": "customfield_pts", "name": "Story Points"},
          {"id": "customfield_spr", "name": "Sprint"}, {"id": "comment", "name": "Comment"}]
SCHEMA = {"customfield_ac": {"type": "string"}, "customfield_pts": {"type": "number"},
          "fixVersions": {"type": "array", "items": "version"}}
SPRINTS = {"4.1": 41, "4.2": 42}
WINDOW = {"since": "2026-12-08T10:50-04:00", "until": "2026-12-10T10:50-04:00"}


def sprint_value(name):
    return "com.atlassian.greenhopper.service.sprint.Sprint@1a[id=%d,rapidViewId=7,state=ACTIVE,name=%s,goal=]" % (
        SPRINTS[name], name)


def change(when, who, field, fid, old, new):
    return {"created": when, "author": {"name": who},
            "items": [{"field": field, "fieldId": fid, "fromString": old, "toString": new}]}


def ac_change(when, who, old, new):
    return change(when, who, "Acceptance Criteria", "customfield_ac", old, new)


class FakeJira:
    """Just enough of jira.Jira for the commands under test."""

    def __init__(self):
        self.issues = {}
        self.writes = []
        self.fail_write_on = None  # a key: its next write raises, like a dropped connection
        self.missing_history = {}  # key -> entries Jira holds but did not return

    def add(self, key, status="Done", assignee=ME, ac=None, points=None, fix=("Product Increment 3",),
            sprint=None, editable=("customfield_ac", "customfield_pts", "fixVersions"), histories=(), comments=()):
        self.issues[key] = {
            "fields": {"summary": "Story " + key, "status": {"name": status},
                       "assignee": {"name": assignee} if assignee else None,
                       "fixVersions": [{"name": v} for v in fix], "customfield_ac": ac, "customfield_pts": points,
                       "customfield_spr": [sprint_value(sprint)] if sprint else None},
            "editable": list(editable), "histories": list(histories), "comments": list(comments)}

    def fields(self):
        return FIELDS

    def fid(self, name):
        for f in FIELDS:
            if f["id"] == name:
                return f["id"]
        return next((f["id"] for f in FIELDS if f["name"].lower() == (name or "").lower()), None)

    def search(self, jql, fields, limit=None):
        m = re.search(r"key in \(([^)]*)\)", jql)
        keys = [k.strip() for k in m.group(1).split(",")] if m else sorted(self.issues)
        if "sprint is not EMPTY" in jql:
            keys = [k for k in keys if self.issues[k]["fields"]["customfield_spr"]]
        out = [{"key": k, "fields": {f: copy.deepcopy(self.issues[k]["fields"].get(f)) for f in fields.split(",")}}
               for k in keys if k in self.issues]
        return out, len(out)

    def call(self, method, path, body=None):
        if path == "/myself":
            return {"name": ME}
        if re.fullmatch(r"/project/[A-Z]+/versions", path):
            return [{"name": "Product Increment %d" % n} for n in (3, 4, 5)]
        m = re.fullmatch(r"/issue/([A-Z]+-\d+)(/[a-z]+)?(?:\?(.*))?", path)
        key, sub, query = m.group(1), m.group(2), m.group(3)
        iss = self.issues[key]
        if method == "GET":
            q = urllib.parse.parse_qs(query or "")
            if sub == "/editmeta":
                return {"fields": {f: {"name": f, "schema": SCHEMA[f]} for f in iss["editable"]}}
            if sub == "/comment":
                return {"comments": copy.deepcopy(iss["comments"])}
            want = [f for f in q.get("fields", [""])[0].split(",") if f]
            fields = {f: copy.deepcopy(iss["fields"].get(f)) for f in want}
            if "comment" in want:
                fields["comment"] = {"comments": copy.deepcopy(iss["comments"]), "total": len(iss["comments"])}
            doc = {"key": key, "fields": fields}
            if "changelog" in q.get("expand", [""])[0]:
                hs = copy.deepcopy(iss["histories"])
                doc["changelog"] = {"startAt": 0, "maxResults": len(hs), "histories": hs,
                                    "total": len(hs) + self.missing_history.get(key, 0)}
            return doc
        if self.fail_write_on == key:
            self.fail_write_on = None
            raise ConnectionError("network dropped")
        if method == "PUT" and sub is None:
            iss["fields"].update(copy.deepcopy(body["fields"]))
            self.writes.append(("PUT", key, body["fields"]))
            return None
        if method == "POST" and sub == "/comment":
            c = {"id": str(100 + len(self.writes)), "author": {"name": ME}, "body": body["body"],
                 "created": "2026-12-10T11:30:00.000-0400"}
            iss["comments"].append(c)
            self.writes.append(("COMMENT", key, body["body"]))
            return c
        raise AssertionError("unexpected %s %s" % (method, path))

    def agile(self, method, path, body=None):
        m = re.fullmatch(r"/sprint/(\d+)/issue", path)
        name = next(n for n, i in SPRINTS.items() if m and i == int(m.group(1))) if m else None
        for k in body["issues"]:
            if self.fail_write_on == k:
                self.fail_write_on = None
                raise ConnectionError("network dropped")
            self.issues[k]["fields"]["customfield_spr"] = [sprint_value(name)] if name else None
            self.writes.append(("SPRINT", k, name or "backlog"))


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.saved = (jira.CFG, jira.work_dir, os.environ.pop("JIRA_FLOW_READ_ONLY", None))
        jira.CFG = {}
        jira.work_dir = lambda: Path(self.tmp.name)
        self.fake = FakeJira()

    def tearDown(self):
        jira.CFG, jira.work_dir, env = self.saved
        if env is not None:
            os.environ["JIRA_FLOW_READ_ONLY"] = env
        self.tmp.cleanup()

    def run_cmd(self, method, flags=None, pos=(), yes=False, allow_write=True):
        """(stdout, exit code) of one command on a fresh Tool."""
        t = jira.open_tool(allow_write=allow_write, yes=yes, flags=flags, client=self.fake)
        t.pos = list(pos)
        out, code = io.StringIO(), 0
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            try:
                getattr(t, method)(*([t.pos[0]] if method.startswith("do_") else []))
            except SystemExit as e:
                code = e.code if isinstance(e.code, int) else 1
        return out.getvalue(), code

    def plan_file(self, plan):
        p = Path(self.tmp.name) / "plan.json"
        p.write_text(json.dumps(plan), encoding="utf-8")
        return str(p)

    def logs(self):
        return sorted(Path(self.tmp.name).glob("apply-*.json"))


class HistoryCommand(Base):
    def test_substantive_ac_changes_in_the_window(self):
        f = self.fake
        f.add("VTA-1", histories=[ac_change("2026-12-09T15:53:15.451+0100", "BA", None, "Given a")])
        f.add("VTA-2", histories=[ac_change("2026-12-10T06:12:33.639-0400", "BA", None, "None")])
        f.add("VTA-3", histories=[ac_change("2026-12-09T09:00:00.000-0400", "BA", None, "Given b"),
                                  ac_change("2026-12-10T06:09:59.314-0400", "BA", "Given b", "None")])
        f.add("VTA-4", histories=[ac_change("2026-12-08T09:00:00.000-0400", "BA", None, "too early")])
        f.add("VTA-5", histories=[change("2026-12-09T09:00:00.000-0400", "BA", "status", "status", "Opened", "Done")])
        f.add("VTA-6")
        f.missing_history["VTA-6"] = 120
        out, code = self.run_cmd("cmd_history", dict(WINDOW, jql="project = VTA", field="Acceptance Criteria",
                                                     substantive=True))
        self.assertEqual(code, 0)
        listed = re.findall(r"^(VTA-\d+) \|", out, re.M)
        self.assertEqual(listed, ["VTA-1", "VTA-3", "VTA-6"])
        self.assertIn("Acceptance Criteria: Added |", out)
        self.assertIn("Acceptance Criteria: Added then cleared", out)
        self.assertIn("INCOMPLETE changelog", out)
        self.assertIn("VTA-6", out.split("INCOMPLETE")[1])
        plain, _ = self.run_cmd("cmd_history", dict(WINDOW, jql="project = VTA", field="Acceptance Criteria"))
        self.assertIn("VTA-2 |", plain)  # placeholder-only edits are hidden only with --substantive

    def test_stakeholder_table_by_me_with_comments(self):
        f = self.fake
        f.add("VTA-7", histories=[ac_change("2026-12-10T11:20:00.000-0400", ME, "old", "new"),
                                  ac_change("2026-12-10T11:21:00.000-0400", "BA", "new", "newer")],
              comments=[{"id": "1", "author": {"name": ME}, "body": "Gap: reset may be forced.",
                         "created": "2026-12-10T11:25:00.000-0400"}])
        f.add("VTA-8", comments=[{"id": "2", "author": {"name": "BA"}, "body": "Not mine",
                                  "created": "2026-12-10T11:25:00.000-0400"}])
        f.add("VTA-9", histories=[change("2026-12-10T11:26:00.000-0400", ME, "Story Points", "customfield_pts", "3", "5")])
        out, _ = self.run_cmd("cmd_history", {"jql": "project = VTA", "since": "2026-12-10T11:00-04:00",
                                              "until": "2026-12-10T11:45-04:00", "by": "me", "comments": True,
                                              "md": True})
        self.assertIn("| Jira | Summary | AC updated | Comment added | Status | Other fields |", out)
        self.assertIn("| VTA-7 | Story VTA-7 | Revised | Gap: reset may be forced. |  |  |", out)
        self.assertIn("| VTA-9 | Story VTA-9 |  |  |  | Story Points: Revised |", out)
        self.assertNotIn("VTA-8", out)
        self.assertIn("2 issues; AC updated on 1; comments on 1.", out)


class ApplyCommand(Base):
    def setUp(self):
        super().setUp()
        self.fake.add("VTA-10", ac="Given old", status="Done")
        self.fake.add("VTA-11", ac="Given old 2", status="Done", assignee="RADEK")

    def plan(self, force=True, expect_status="Done"):
        return [{"key": "VTA-10", "set": {"Acceptance Criteria": {"from": "Given old", "to": "Given new"}},
                 "comment": "Gap: x.", "expect": {"status": expect_status, "assignee": ME}},
                {"key": "VTA-11", "set": {"Acceptance Criteria": {"from": "Given old 2", "to": "Given new 2"}},
                 "comment": "Gap: y.", "expect": {"status": "Done", "assignee": "RADEK"}, "forceOwner": force}]

    def test_dry_run_changes_nothing_and_names_other_owners(self):
        out, code = self.run_cmd("cmd_apply", pos=[self.plan_file(self.plan())])
        self.assertEqual(code, 0)
        self.assertEqual(self.fake.writes, [])
        self.assertIn("OTHER PEOPLE'S ISSUES", out)
        self.assertIn("VTA-11  assigned to RADEK", out)
        self.assertIn("PLAN VTA-10: Acceptance Criteria", out)
        self.assertIn("(dry run - add --yes to apply)", out)
        self.assertEqual(self.logs(), [])

    def test_apply_verifies_logs_and_a_replay_has_nothing_to_do(self):
        path = self.plan_file(self.plan())
        out, code = self.run_cmd("cmd_apply", pos=[path], yes=True)
        self.assertEqual(code, 0, out)
        self.assertIn("OK   VTA-10: Acceptance Criteria, comment written and checked", out)
        self.assertEqual(self.fake.issues["VTA-11"]["fields"]["customfield_ac"], "Given new 2")
        log = json.loads(self.logs()[0].read_text(encoding="utf-8"))
        self.assertEqual([r["result"] for r in log["results"]], ["applied", "applied"])
        writes = len(self.fake.writes)
        out, code = self.run_cmd("cmd_apply", pos=[path])
        self.assertEqual(code, 0)
        self.assertEqual(out.count("nothing to change"), 2)
        self.assertNotIn("dry run - add --yes", out)
        out, code = self.run_cmd("cmd_apply", pos=[path], yes=True)
        self.assertEqual((code, len(self.fake.writes)), (0, writes))

    def test_stale_expect_and_changed_field_and_other_owner_are_skipped(self):
        self.fake.issues["VTA-10"]["fields"]["customfield_ac"] = "Given edited by a BA"
        out, code = self.run_cmd("cmd_apply", pos=[self.plan_file(self.plan(force=False))], yes=True)
        self.assertEqual(code, 3)
        self.assertIn("SKIP VTA-10: Acceptance Criteria changed in Jira since the plan was made", out)
        self.assertIn("SKIP VTA-11: assigned to RADEK", out)
        self.assertEqual([w for w in self.fake.writes if w[0] == "PUT"], [])
        self.assertEqual(self.fake.issues["VTA-10"]["fields"]["customfield_ac"], "Given edited by a BA")
        out, code = self.run_cmd("cmd_apply", pos=[self.plan_file(self.plan(expect_status="In E2E Int Test"))])
        self.assertEqual(code, 3)
        self.assertIn("SKIP VTA-10: status is now 'Done', the plan expected 'In E2E Int Test'", out)

    def test_a_run_killed_midway_is_recovered_by_a_rerun(self):
        path = self.plan_file(self.plan())
        self.fake.fail_write_on = "VTA-11"
        out, code = self.run_cmd("cmd_apply", pos=[path], yes=True)
        self.assertEqual(code, 1)
        first = json.loads(self.logs()[0].read_text(encoding="utf-8"))
        self.assertEqual([(r["key"], r["result"]) for r in first["results"]], [("VTA-10", "applied"), ("VTA-11", "failed")])
        out, code = self.run_cmd("cmd_apply", pos=[path], yes=True)
        self.assertEqual(code, 0, out)
        self.assertIn("OK   VTA-10: nothing to change", out)
        for k, body in (("VTA-10", "Gap: x."), ("VTA-11", "Gap: y.")):
            self.assertEqual(sum(1 for c in self.fake.issues[k]["comments"] if c["body"] == body), 1)
        self.assertEqual(self.fake.issues["VTA-11"]["fields"]["customfield_ac"], "Given new 2")

    def test_fix_version_off_screen_and_sprint(self):
        self.fake.add("VTA-12", editable=("customfield_ac",), sprint="4.1")
        self.fake.add("VTA-13", sprint="4.2")
        plan = [{"key": "VTA-12", "set": {"Fix Version/s": {"from": ["Product Increment 3"], "to": ["PI 4"]}},
                 "sprint": "4.2"}]
        out, code = self.run_cmd("cmd_apply", pos=[self.plan_file(plan)], yes=True)
        self.assertEqual(code, 3)
        self.assertIn("Fix Version/s is not on this issue's edit screen", out)
        self.assertIn("OK   VTA-12: sprint written and checked", out)
        self.assertIn("name=4.2", self.fake.issues["VTA-12"]["fields"]["customfield_spr"][0])

    def test_bad_plan_is_refused_before_any_read(self):
        out, code = self.run_cmd("cmd_apply", pos=[self.plan_file([{"key": "VTA-10", "set": {"F": "x"}}])])
        self.assertEqual(code, 1)
        self.assertEqual(self.fake.writes, [])

    def test_draft_plan_reads_current_values(self):
        out, _ = self.run_cmd("cmd_draft_plan", {"field": "Acceptance Criteria,Fix Version/s"}, pos=["VTA-10", "VTA-11"])
        plan = json.loads(out)
        self.assertEqual(plan[0], {"key": "VTA-10", "expect": {"status": "Done", "assignee": ME},
                                   "set": {"Acceptance Criteria": {"from": "Given old", "to": "Given old"},
                                           "Fix Version/s": {"from": ["Product Increment 3"],
                                                             "to": ["Product Increment 3"]}}})
        self.assertEqual(jira.jt.validate_plan(plan), [])


class SmallCommands(Base):
    def test_comment_once(self):
        self.fake.add("VTA-20")
        for _ in range(2):
            out, _ = self.run_cmd("do_comment", {"text": "Gap: z.", "once": True}, pos=["VTA-20"], yes=True)
        self.assertEqual(len(self.fake.issues["VTA-20"]["comments"]), 1)
        self.assertIn("SKIP VTA-20: the same comment of yours is already there", out)

    def test_fixversion(self):
        self.fake.add("VTA-21", editable=("customfield_ac",))
        self.fake.add("VTA-22")
        out, _ = self.run_cmd("do_fixversion", {"set": "PI 4"}, pos=["VTA-21"])
        self.assertIn("SKIP VTA-21: Fix Version/s is not on this issue's edit screen", out)
        out, _ = self.run_cmd("do_fixversion", {"set": "PI 4"}, pos=["VTA-22"])
        self.assertIn("'PI 4' -> 'Product Increment 4'", out)
        self.assertIn("PLAN VTA-22: fixVersions Product Increment 3 -> Product Increment 4", out)
        self.assertEqual(self.fake.writes, [])
        self.run_cmd("do_fixversion", {"add": "Product Increment 5"}, pos=["VTA-22"], yes=True)
        self.assertEqual([v["name"] for v in self.fake.issues["VTA-22"]["fields"]["fixVersions"]],
                         ["Product Increment 3", "Product Increment 5"])

    def test_open_tool_read_only_rules(self):
        jira.CFG = {"read_only": True}
        self.assertFalse(jira.open_tool(yes=True, client=self.fake).yes)
        self.assertTrue(jira.open_tool(allow_write=True, yes=True, client=self.fake).yes)
        os.environ["JIRA_FLOW_READ_ONLY"] = "1"
        try:
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                jira.open_tool(allow_write=True, yes=True, client=self.fake)
            self.assertFalse(jira.open_tool(yes=True, client=self.fake).yes)
            self.fake.add("VTA-23", ac="a")
            plan = [{"key": "VTA-23", "set": {"Acceptance Criteria": {"from": "a", "to": "b"}}}]
            self.run_cmd("cmd_apply", pos=[self.plan_file(plan)], yes=True, allow_write=False)
            self.assertEqual(self.fake.writes, [])
        finally:
            os.environ.pop("JIRA_FLOW_READ_ONLY", None)


if __name__ == "__main__":
    unittest.main()
