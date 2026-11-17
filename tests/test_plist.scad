use <../scad/lib/plist.scad>

module assert_true(cond, msg="assert_true failed") {
  if (!cond) {
    echo(str("FAIL: ", msg)); assert(cond, msg);
  }
  else echo(str("PASS: ", msg));
}
module assert_eq(actual, expected, name="") {
  assert_true(actual == expected,
              str(name, " expected=", expected, " actual=", actual));
}

module test_plist_remove_by_keys() {
  p = ["size", [5, 10],
       "dia", 4,
       "color", "red"];

  assert_eq(plist_remove_by_keys("dia", p),
            ["size", [5, 10],
             "color", "red"],
            "remove_by_keys one");

  assert_eq(plist_remove_by_keys(["dia","none"], p),
            ["size", [5, 10],
             "color", "red"],
            "remove_by_keys many");

  assert_eq(plist_remove_by_keys(["size","color","dia"], p),
            [],
            "remove_by_keys all");

  assert_eq(plist_remove_by_keys([], p),
            p,
            "remove_by_keys empty list");
}

module test_plist_merge() {
  a = ["a", 1,
       "b", 2];
  b = ["b", 20,
       "c", 30];
  assert_eq(plist_merge(a, b),
            ["a", 1,
             "b", 20,
             "c", 30],
            "merge override + append");

  defaults = ["dia", 4,
              "size", [5, 10]];
  opts     = ["dia", 3.5];
  assert_eq(plist_merge(defaults, opts),
            ["dia", 3.5,
             "size", [5, 10]],
            "merge_with_defaults");

  new_opts     = ["dia", 3.5,
                  "new_prop", 3];
  assert_eq(plist_merge(defaults, new_opts),
            ["dia", 3.5,
             "size", [5, 10],
             "new_prop", 3],
            "merge_with_defaults");
}

module test_plist_merge_all() {
  assert_eq(plist_merge_all([]), [], "merge_all empty input");
  assert_eq(plist_merge_all([[], [], []]), [], "merge_all empty plists");

  single = ["a", 1,
            "a", 2];
  assert_eq(plist_merge_all([single]),
            single,
            "merge_all single plist unchanged");

  assert_eq(plist_merge_all([["a", 1,
                              "b", 2],
                             ["b", 20,
                              "c", 30],
                             ["a", 10,
                              "d", 40]]),
            ["a", 10,
             "b", 20,
             "c", 30,
             "d", 40],
            "merge_all later overrides preserve key order");

  assert_eq(plist_merge_all([[], ["a", 1], [], ["b", 2], []]),
            ["a", 1,
             "b", 2],
            "merge_all handles empty plists between values");

  assert_eq(plist_merge_all([["nested", ["a", 1,
                                         "b", 2],
                              "value", 3],
                             ["nested", ["c", 4],
                              "value", undef]]),
            ["nested", ["c", 4],
             "value", undef],
            "merge_all replaces nested lists and accepts undef values");

  assert_eq(plist_merge_all([["a", 1,
                              "a", 2],
                             ["b", 3,
                              "b", 4],
                             ["a", 5,
                              "a", 6]]),
            ["a", 5,
             "a", 5,
             "b", 3,
             "b", 3],
            "merge_all preserves plist_merge duplicate key behavior");
}

module test_plist_maybe_from_percent() {
  p = ["width", "25%",
       "height", 12,
       "decimal", "12.5%",
       "suffix_optional", "40"];

  assert_eq(plist_maybe_from_percent("width", p, 0, 200),
            50,
            "convert percent property to absolute value");
  assert_eq(plist_maybe_from_percent("decimal", p, 0, 240),
            30,
            "convert decimal percent property");
  assert_eq(plist_maybe_from_percent("suffix_optional", p, 0, 200),
            80,
            "convert string without percent suffix");
  assert_eq(plist_maybe_from_percent("height", p, 0, 200),
            12,
            "leave numeric property unchanged");
  assert_eq(plist_maybe_from_percent("missing", p, "10%", 200),
            20,
            "convert string default");
  assert_eq(plist_maybe_from_percent("missing", p, 7, 200),
            7,
            "leave numeric default unchanged");
  assert_eq(plist_maybe_from_percent("width", p, 0, 0),
            0,
            "convert percent against zero total");
}

module test_plist_patch() {
  preset = ["insert", ["d", 4,
                        "h", 6,
                        "mount", ["clearance", 0.2, "color", "red"]],
            "labels", ["left", "right", "front", "rear"],
            "size", [10, 20, 30],
            "optional", undef];
  assert_eq(plist_patch(preset, []), preset, "patch empty input preserves base");
  assert_eq(plist_patch([], []), [], "patch empty base and patches");
  assert_eq(plist_patch(preset, [[["insert", "d"], 4.6],
                                 [["insert", "mount", "color"], "blue"],
                                 [["size"], [5, 6, 7]]]),
            ["insert", ["d", 4.6,
                         "h", 6,
                         "mount", ["clearance", 0.2, "color", "blue"]],
             "labels", ["left", "right", "front", "rear"],
             "size", [5, 6, 7],
             "optional", undef],
            "patch nested paths preserves siblings and key order");
  assert_eq(plist_get("labels", plist_patch(preset,
               [[["labels"], ["front", "back"]]])),
            ["front", "back"], "patch replaces plist-shaped plain lists whole");
  assert_eq(plist_get("insert", plist_patch(preset,
               [[["insert"], ["d", 5]]])),
            ["d", 5], "patch replaces nested plists whole at leaf paths");
  assert_eq(plist_patch(["items", [["d", 2], ["d", 3]]],
                         [[["items"], [["d", 4]]]]),
            ["items", [["d", 4]]], "patch replaces collections of plists whole");
  cleared = plist_patch(preset, [[["labels"], []],
                                 [["insert"], undef],
                                 [["optional"], false]]);
  assert_eq(plist_get("labels", cleared), [], "patch accepts empty replacement");
  assert_true(plist_has("insert", cleared) && is_undef(plist_get("insert", cleared)),
              "patch undef retains the key");
  assert_eq(plist_get("optional", cleared), false,
            "patch existing undef is a present property");
  assert_eq(plist_patch(["a", ["x", 1, "y", 2]],
                         [[["a", "x"], 3],
                          [["a"], ["z", 4]],
                          [["a", "z"], 5],
                          [["a", "z"], 6]]),
            ["a", ["z", 6]], "patches apply sequentially including parent replacement");
  assert_eq(plist_patch(["a", ["x", 1, "x", 2], "a", ["x", 3]],
                         [[["a", "x"], 4]]),
            ["a", ["x", 4, "x", 2], "a", ["x", 3]],
            "patch updates only first matching keys at every level");
  assert_eq(plist_patch(["a.b", 1, "", 2],
                         [[["a.b"], 0], [[""], ""]]),
            ["a.b", 0, "", ""], "patch keys are literal strings");
  assert_eq(plist_patch(["directions", ["left", "right", "front", "rear"]],
                         [[["directions", "left"], "west"]]),
            ["directions", ["left", "west", "front", "rear"]],
            "explicit paths authorize plist traversal of ambiguous lists");
}

test_plist_merge();
test_plist_merge_all();
test_plist_patch();
test_plist_remove_by_keys();
test_plist_maybe_from_percent();
