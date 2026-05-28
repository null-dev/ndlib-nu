# Operations that can be applied on any value (e.g. strings, lists, records, etc...)
# -----------------------------------------------------------------------------

# Check if the input value is a string.
@example "string is a string" { "hello" | value is-string } --result true
@example "int is not a string" { 42 | value is-string } --result false
export def "value is-string" []: any -> bool {
    ($in | describe -d | get type) == "string"
}

# Check if the input value is an integer.
@example "int is an int" { 42 | value is-int } --result true
@example "float is not an int" { 3.14 | value is-int } --result false
export def "value is-int" []: any -> bool {
    ($in | describe -d | get type) == "int"
}

# Check if the input value is a float.
@example "float is a float" { 3.14 | value is-float } --result true
@example "int is not a float" { 42 | value is-float } --result false
export def "value is-float" []: any -> bool {
    ($in | describe -d | get type) == "float"
}

# Check if the input value is a boolean.
@example "bool is a bool" { true | value is-bool } --result true
@example "int is not a bool" { 0 | value is-bool } --result false
export def "value is-bool" []: any -> bool {
    ($in | describe -d | get type) == "bool"
}

# Check if the input value is a record.
@example "record is a record" { {a: 1} | value is-record } --result true
@example "list is not a record" { [1 2] | value is-record } --result false
export def "value is-record" []: any -> bool {
    ($in | describe -d | get type) == "record"
}

# Check if the input value is a list (but not a table).
@example "list is a list" { [1 2 3] | value is-list } --result true
@example "record is not a list" { {a: 1} | value is-list } --result false
@example "table is not a plain list" { [[name]; [alice]] | value is-list } --result false
export def "value is-list" []: any -> bool {
    let d = $in | describe -d
    ($d | get type) == "list" and not (($d | get detailed_type) | str starts-with "table")
}

# Check if the input value is a table (a list of uniform records).
@example "table is a table" { [[name]; [alice]] | value is-table } --result true
@example "plain list is not a table" { [1 2] | value is-table } --result false
export def "value is-table" []: any -> bool {
    ($in | describe -d | get detailed_type) | str starts-with "table"
}

# Check if the input value is null.
@example "null is null" { null | value is-null } --result true
@example "empty string is not null" { "" | value is-null } --result false
export def "value is-null" []: any -> bool {
    ($in | describe -d | get type) == "nothing"
}

# Check if the input value is a closure.
@example "closure is a closure" { {|| 42} | value is-closure } --result true
@example "string is not a closure" { "fn" | value is-closure } --result false
export def "value is-closure" []: any -> bool {
    ($in | describe -d | get type) == "closure"
}

# Check if the input value is a binary (raw bytes).
@example "binary is binary" { 0x[FF] | value is-binary } --result true
@example "string is not binary" { "bytes" | value is-binary } --result false
export def "value is-binary" []: any -> bool {
    ($in | describe -d | get type) == "binary"
}

# Recursively search a value, passing the path to each visited value as a cell
# path. An empty path represents the input value itself.
def where-nested-at [
    predicate: closure      # The test function to run over each element and cell path
    path_entries: list<any> # The path entries for the current value
]: any -> list<any> {
    let input = $in
    let input_type = $input | describe -d | get type

    let matches = if (do $predicate $input ($path_entries | into cell-path)) { [$input] } else { [] }
    let nested_values = if $input_type == "record" {
        $input | items {|key, value| { value: $value, path_entries: ($path_entries ++ [$key]) } }
    } else if $input_type == "list" or $input_type == "table" {
        $input | enumerate | each {|item| { value: $item.item, path_entries: ($path_entries ++ [$item.index]) } }
    } else { [] }

    $matches ++ ($nested_values | reduce --fold [] {|item, matches|
        $matches ++ ($item.value | where-nested-at $predicate $item.path_entries)
    })
}

# Iterate through the value and all nested values, returning a list of all
# values that match the predicate. The predicate receives each value as its first
# positional argument and the cell path as its second positional argument.
@search-terms cherry-pick filter recursive
@example "match the input value itself" { 42 | where-nested {|value| $value == 42 } } --result [42]
@example "find a value by path" { {a: [one two], b: {c: three}} | where-nested {|value, path| $path == $.b.c } } --result [three]
@example "find a table value by row, field, and index" { [[name tags]; [alice [dev ops]] [bob [qa]]] | where-nested {|value, path| $path == $.0.tags.1 } } --result [ops]
@example "find strings below a record field" { {a: [one two], b: {c: three}} | where-nested {|value, path| ($value | describe) == "string" and $path in [$.a.0 $.a.1] } } --result [one two]
export def where-nested [
    predicate: closure      # The test function to run over each element and cell path
]: any -> list<any> {
    let input = $in
    $input | where-nested-at $predicate []
}

# Recursively map a value, passing the path to each visited value as a cell path.
# An empty path represents the input value itself.
def each-nested-at [
    mapper: closure         # The function to run over each element and cell path
    path_entries: list<any> # The path entries for the current value
]: any -> list<any> {
    let input = $in
    let input_type = $input | describe -d | get type

    let mapped = [(do $mapper $input ($path_entries | into cell-path))]
    let nested_values = if $input_type == "record" {
        $input | items {|key, value| { value: $value, path_entries: ($path_entries ++ [$key]) } }
    } else if $input_type == "list" or $input_type == "table" {
        $input | enumerate | each {|item| { value: $item.item, path_entries: ($path_entries ++ [$item.index]) } }
    } else { [] }

    $mapped ++ ($nested_values | reduce --fold [] {|item, mapped|
        $mapped ++ ($item.value | each-nested-at $mapper $item.path_entries)
    })
}

# Apply a function to the value and all nested values, returning the results in a
# flat list. The function receives each value as its first positional argument and
# the cell path as its second positional argument.
@search-terms map transform recursive
@example "return the depth of each value" { {a: [one two], b: 3} | each-nested {|value, path| $path | describe -d | get length } } --result [0 1 2 2 1]
@example "return each value path" { {a: [one two], b: {c: three}} | each-nested {|value, path| $path } } --result [$. $.a $.a.0 $.a.1 $.b $.b.c]
@example "transform a table by row and field path" { [[name tags]; [alice [dev ops]]] | each-nested {|value, path| { path: $path, value: $value } } | where path == $.0.tags.1 | get value.0 } --result ops
export def each-nested [
    mapper: closure         # The function to run over each element and cell path
]: any -> list<any> {
    let input = $in
    $input | each-nested-at $mapper []
}

# Recursively map a value in place, passing the path to each visited value as a
# cell path. Children are mapped before their parents.
def each-nested-in-place-at [
    mapper: closure         # The function to run over each element and cell path
    path_entries: list<any> # The path entries for the current value
]: any -> any {
    let input = $in
    let input_type = $input | describe -d | get type

    let mapped = if $input_type == "record" {
        $input | items {|key, value|
            {
                key: $key,
                value: ($value | each-nested-in-place-at $mapper ($path_entries ++ [$key])),
            }
        } | reduce --fold {} {|item, record|
            $record | insert $item.key $item.value
        }
    } else if $input_type == "list" or $input_type == "table" {
        $input | enumerate | each {|item|
            $item.item | each-nested-in-place-at $mapper ($path_entries ++ [$item.index])
        }
    } else {
        $input
    }

    do $mapper $mapped ($path_entries | into cell-path)
}

# Apply a function to the value and all nested values while retaining the nested
# structure. The function receives each value as its first positional argument
# and the cell path as its second positional argument. Nested values are
# transformed before their parent values.
@search-terms map transform recursive inplace depth-first
@example "increment nested numbers" { {a: [1 2], b: {c: 3}} | each-nested-in-place {|value| if (($value | describe) == "int") { $value + 1 } else { $value } } } --result {a: [2 3], b: {c: 4}}
@example "transform a value by path" { {a: [one two], b: three} | each-nested-in-place {|value, path| if $path == $.a.1 { $value | str upcase } else { $value } } } --result {a: [one TWO], b: three}
@example "map table cells in place" { [[name count]; [alice 1] [bob 2]] | each-nested-in-place {|value| if (($value | describe) == "int") { $value * 10 } else { $value } } } --result [[name count]; [alice 10] [bob 20]]
export def each-nested-in-place [
    mapper: closure         # The function to run over each element and cell path
]: any -> any {
    let input = $in
    $input | each-nested-in-place-at $mapper []
}
