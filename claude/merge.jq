# Merge dotfiles settings (.[1]) into the user's existing settings.json (.[0]).
# - objects merge recursively, scalars from dotfiles win
# - arrays are unioned (existing order kept, new items appended)
# - hook entries previously installed by dotfiles (marked "# dotfiles") are
#   dropped first, so editing a hook here never leaves stale duplicates;
#   hooks added by other tools (Orca, IDEs, plugins) are preserved.
def merge($a; $b):
  if ($a|type) == "object" and ($b|type) == "object" then
    reduce ($b|keys_unsorted[]) as $k ($a; .[$k] = merge($a[$k]; $b[$k]))
  elif ($a|type) == "array" and ($b|type) == "array" then
    $a + [$b[] as $x | select(any($a[]; . == $x) | not) | $x]
  elif $b == null then $a
  else $b end;

def strip_managed_hooks:
  if (.hooks|type) == "object" then
    .hooks |= with_entries(.value |= map(select(
      ([.hooks[]? | (.command // "") | contains("# dotfiles")] | any) | not)))
  else . end;

# Keep a statusLine owned by another tool (e.g. Orca) unless FORCE_STATUSLINE=1.
.[0] as $old
| merge($old | strip_managed_hooks; .[1])
| if ($old.statusLine != null)
     and (($old.statusLine.command // "") | contains("# dotfiles") | not)
     and ($ENV.FORCE_STATUSLINE // "0") != "1"
  then .statusLine = $old.statusLine else . end
