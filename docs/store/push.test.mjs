import assert from "node:assert/strict";
import { test } from "node:test";
import { compare, EDITABLE, localTexts, whatsNewVersion } from "./push.mjs";

const local = localTexts();
const editable = "PREPARE_FOR_SUBMISSION";
const matching = { versionString: "1.1", whatsNewVersion: whatsNewVersion() };

test("docs/store holds the six fields for en-US and vi", () => {
  assert.deepEqual(Object.keys(local), ["en-US", "vi"]);
  for (const fields of Object.values(local)) {
    assert.deepEqual(Object.keys(fields), [
      "name", "subtitle", "promotionalText", "keywords", "description", "whatsNew",
    ]);
    assert.ok(Object.values(fields).every((text) => text.length > 0));
  }
});

test("apply cannot touch a non-editable version", () => {
  for (const state of ["READY_FOR_SALE", "IN_REVIEW", "PENDING_DEVELOPER_RELEASE", undefined]) {
    const result = compare({ local, remote: {}, appInfoState: editable, versionState: state });
    assert.equal(result.versionEditable, false);
    assert.equal(result.patches.length, 0, `version ${state} blocked no writes`);
    assert.equal(result.diffs.length, 12);
  }
});

test("the What's New heading names the version in both store files", () => {
  assert.equal(whatsNewVersion(), "1.1");
});

test("apply never writes an unchanged field", () => {
  const remote = structuredClone(local);
  remote["vi"].keywords = "old keywords";
  const result = compare({ local, remote, appInfoState: editable, versionState: editable, ...matching });
  assert.deepEqual(result.diffs, [{ locale: "vi", field: "keywords" }]);
  assert.deepEqual(result.patches, [
    { locale: "vi", field: "keywords", value: local.vi.keywords },
  ]);
});

test("apply writes only differing fields on editable records", () => {
  for (const state of EDITABLE) {
    const result = compare({ local, remote: {}, appInfoState: state, versionState: state, ...matching });
    assert.equal(result.versionEditable, true);
    assert.equal(result.whatsNewMatches, true);
    assert.equal(result.patches.length, 12);
    assert.deepEqual(result.diffs.map((d) => d.field), [
      "name", "subtitle", "promotionalText", "keywords", "description", "whatsNew",
      "name", "subtitle", "promotionalText", "keywords", "description", "whatsNew",
    ]);
  }
});

test("a non-editable app info blocks only name and subtitle", () => {
  const result = compare({
    local,
    remote: {},
    appInfoState: "READY_FOR_SALE",
    versionState: editable,
    ...matching,
  });
  assert.equal(result.patches.some((p) => p.field === "name" || p.field === "subtitle"), false);
  assert.equal(result.patches.length, 8);
});

test("What's New is left alone when its version differs from the editable version", () => {
  const result = compare({
    local,
    remote: {},
    appInfoState: editable,
    versionState: editable,
    versionString: "1.0",
    whatsNewVersion: "1.1",
  });
  assert.equal(result.whatsNewMatches, false);
  assert.match(result.whatsNewReason, /1\.1/);
  assert.match(result.whatsNewReason, /1\.0/);
  assert.equal(result.patches.length, 10);
  assert.equal(result.patches.some((p) => p.field === "whatsNew"), false);
  assert.equal(result.diffs.filter((d) => d.field === "whatsNew").length, 2);
});

test("What's New is written when its version matches the editable version", () => {
  const result = compare({
    local,
    remote: {},
    appInfoState: editable,
    versionState: editable,
    versionString: "1.1",
    whatsNewVersion: "1.1",
  });
  assert.equal(result.whatsNewMatches, true);
  assert.equal(result.whatsNewReason, null);
  assert.equal(result.patches.filter((p) => p.field === "whatsNew").length, 2);
});
