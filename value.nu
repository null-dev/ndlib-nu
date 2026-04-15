# Operations that can be applied on any value (e.g. strings, lists, records, etc...)
# -----------------------------------------------------------------------------

# Recursively search a value, passing the path to each visited value as a list of
# keys and indexes. An empty path represents the input value itself.
def where-nested-at [
    predicate: closure      # The test function to run over each element and path
    path: list<any>         # The path to the current value
]: any -> list<any> {
    let input = $in
    let input_type = $input | describe -d | get type

    let matches = if (do $predicate $input $path) { [$input] } else { [] }
    let nested_values = if $input_type == "record" {
        $input | items {|key, value| { value: $value, path: ($path ++ [$key]) } }
    } else if $input_type == "list" or $input_type == "table" {
        $input | enumerate | each {|item| { value: $item.item, path: ($path ++ [$item.index]) } }
    } else { [] }

    $matches ++ ($nested_values | reduce --fold [] {|item, matches|
        $matches ++ ($item.value | where-nested-at $predicate $item.path)
    })
}

# Iterate through the value and all nested values, returning a list of all
# values that match the predicate. The predicate receives each value as its first
# positional argument and the value path as its second positional argument.
@search-terms cherry-pick filter recursive
@example "match the input value itself" { 42 | where-nested {|value| $value == 42 } } --result [42]
@example "find a value by path" { {a: [one two], b: {c: three}} | where-nested {|value, path| $path == [b c] } } --result [three]
@example "find a table value by row, field, and index" { [[name tags]; [alice [dev ops]] [bob [qa]]] | where-nested {|value, path| $path == [0 tags 1] } } --result [ops]
@example "find strings below a record field" { {a: [one two], b: {c: three}} | where-nested {|value, path| ($value | describe) == "string" and ($path | first) == a } } --result [one two]
export def where-nested [
    predicate: closure      # The test function to run over each element and path
]: any -> list<any> {
    let input = $in
    $input | where-nested-at $predicate []
}
