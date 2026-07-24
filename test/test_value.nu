# Tests for value.nu
# Run with: nu test/test_value.nu
use std/testing *
use std/assert
use ../value.nu [
    'value is-string'
    'value is-int'
    'value is-float'
    'value is-bool'
    'value is-record'
    'value is-list'
    'value is-null'
    'value is-closure'
    'value is-binary'
    where-nested
    each-nested
    each-nested-in-place
]

# --- value is-string ---

@test
def 'test is-string: string returns true' [] {
    assert ("hello" | value is-string)
}

@test
def 'test is-string: empty string returns true' [] {
    assert ("" | value is-string)
}

@test
def 'test is-string: int returns false' [] {
    assert not (42 | value is-string)
}

@test
def 'test is-string: null returns false' [] {
    assert not (null | value is-string)
}

# --- value is-int ---

@test
def 'test is-int: int returns true' [] {
    assert (42 | value is-int)
}

@test
def 'test is-int: negative int returns true' [] {
    assert (-1 | value is-int)
}

@test
def 'test is-int: float returns false' [] {
    assert not (3.14 | value is-int)
}

@test
def 'test is-int: string returns false' [] {
    assert not ("42" | value is-int)
}

# --- value is-float ---

@test
def 'test is-float: float returns true' [] {
    assert (3.14 | value is-float)
}

@test
def 'test is-float: int returns false' [] {
    assert not (42 | value is-float)
}

@test
def 'test is-float: string returns false' [] {
    assert not ("3.14" | value is-float)
}

# --- value is-bool ---

@test
def 'test is-bool: true returns true' [] {
    assert (true | value is-bool)
}

@test
def 'test is-bool: false returns true' [] {
    assert (false | value is-bool)
}

@test
def 'test is-bool: int returns false' [] {
    assert not (0 | value is-bool)
}

@test
def 'test is-bool: string returns false' [] {
    assert not ("true" | value is-bool)
}

# --- value is-record ---

@test
def 'test is-record: record returns true' [] {
    assert ({a: 1, b: 2} | value is-record)
}

@test
def 'test is-record: empty record returns true' [] {
    assert ({} | value is-record)
}

@test
def 'test is-record: list returns false' [] {
    assert not ([1 2] | value is-record)
}

@test
def 'test is-record: string returns false' [] {
    assert not ("hello" | value is-record)
}

# --- value is-list ---

@test
def 'test is-list: list returns true' [] {
    assert ([1 2 3] | value is-list)
}

@test
def 'test is-list: empty list returns true' [] {
    assert ([] | value is-list)
}

@test
def 'test is-list: table returns true' [] {
    assert ([[name age]; [alice 30]] | value is-list)
}

@test
def 'test is-list: record returns false' [] {
    assert not ({a: 1} | value is-list)
}

@test
def 'test is-list: string returns false' [] {
    assert not ("hello" | value is-list)
}

# --- value is-null ---

@test
def 'test is-null: null returns true' [] {
    assert (null | value is-null)
}

@test
def 'test is-null: empty string returns false' [] {
    assert not ("" | value is-null)
}

@test
def 'test is-null: zero returns false' [] {
    assert not (0 | value is-null)
}

@test
def 'test is-null: false returns false' [] {
    assert not (false | value is-null)
}

# --- value is-closure ---

@test
def 'test is-closure: closure returns true' [] {
    assert ({|| 42} | value is-closure)
}

@test
def 'test is-closure: closure with args returns true' [] {
    assert ({|x| $x + 1} | value is-closure)
}

@test
def 'test is-closure: string returns false' [] {
    assert not ("fn" | value is-closure)
}

@test
def 'test is-closure: int returns false' [] {
    assert not (42 | value is-closure)
}

# --- value is-binary ---

@test
def 'test is-binary: binary returns true' [] {
    assert (0x[FF] | value is-binary)
}

@test
def 'test is-binary: empty binary returns true' [] {
    assert (0x[] | value is-binary)
}

@test
def 'test is-binary: string returns false' [] {
    assert not ("bytes" | value is-binary)
}

@test
def 'test is-binary: list returns false' [] {
    assert not ([255] | value is-binary)
}

# --- where-nested ---

@test
def 'test where-nested: matches root value' [] {
    assert equal (42 | where-nested {|v| $v == 42}) [42]
}

@test
def 'test where-nested: no match returns empty list' [] {
    assert equal (42 | where-nested {|v| $v == 99}) []
}

@test
def 'test where-nested: finds values in record' [] {
    assert equal ({a: 1, b: 2} | where-nested {|v| ($v | describe) == "int" and $v > 1}) [2]
}

@test
def 'test where-nested: finds values in list' [] {
    assert equal ([1 2 3] | where-nested {|v| ($v | describe) == "int" and $v > 1}) [2 3]
}

@test
def 'test where-nested: finds values by path' [] {
    assert equal ({a: [one two], b: {c: three}} | where-nested {|v, path| $path == $.b.c}) [three]
}

@test
def 'test where-nested: finds nested values in mixed structure' [] {
    assert equal ({a: [one two], b: {c: three}} | where-nested {|v, path| $path in [$.a.0 $.a.1]}) [one two]
}

# --- each-nested ---

@test
def 'test each-nested: maps root value' [] {
    assert equal (42 | each-nested {|v| $v}) [42]
}

@test
def 'test each-nested: visits all values in record' [] {
    let paths = {a: 1, b: 2} | each-nested {|v, path| $path | into string}
    assert ($"$." in $paths)
    assert ($"$.a" in $paths)
    assert ($"$.b" in $paths)
}

@test
def 'test each-nested: visits all values in list' [] {
    let result = [10 20 30] | each-nested {|v| if (($v | describe) == "int") { $v * 2 } else { $v }}
    assert equal $result [[10 20 30] 20 40 60]
}

@test
def 'test each-nested: depth matches path length' [] {
    let depths = {a: [1 2], b: 3} | each-nested {|v, path| $path | describe -d | get length}
    assert equal $depths [0 1 2 2 1]
}

# --- each-nested-in-place ---

@test
def 'test each-nested-in-place: transforms nested ints' [] {
    let result = {a: [1 2], b: {c: 3}} | each-nested-in-place {|v| if (($v | describe) == "int") { $v + 1 } else { $v }}
    assert equal $result {a: [2 3], b: {c: 4}}
}

@test
def 'test each-nested-in-place: identity preserves structure' [] {
    let input = {a: [1 2], b: "hello"}
    let result = $input | each-nested-in-place {|v| $v}
    assert equal $result $input
}

@test
def 'test each-nested-in-place: transforms by path' [] {
    let result = {a: [one two], b: three} | each-nested-in-place {|v, path| if $path == $.a.1 { $v | str uppercase } else { $v }}
    assert equal $result {a: [one TWO], b: three}
}

@test
def 'test each-nested-in-place: transforms table cells' [] {
    let result = [[name count]; [alice 1] [bob 2]] | each-nested-in-place {|v| if (($v | describe) == "int") { $v * 10 } else { $v }}
    assert equal $result [[name count]; [alice 10] [bob 20]]
}

# --- Run all tests ---

test is-string: string returns true
test is-string: empty string returns true
test is-string: int returns false
test is-string: null returns false
test is-int: int returns true
test is-int: negative int returns true
test is-int: float returns false
test is-int: string returns false
test is-float: float returns true
test is-float: int returns false
test is-float: string returns false
test is-bool: true returns true
test is-bool: false returns true
test is-bool: int returns false
test is-bool: string returns false
test is-record: record returns true
test is-record: empty record returns true
test is-record: list returns false
test is-record: string returns false
test is-list: list returns true
test is-list: empty list returns true
test is-list: table returns true
test is-list: record returns false
test is-list: string returns false
test is-null: null returns true
test is-null: empty string returns false
test is-null: zero returns false
test is-null: false returns false
test is-closure: closure returns true
test is-closure: closure with args returns true
test is-closure: string returns false
test is-closure: int returns false
test is-binary: binary returns true
test is-binary: empty binary returns true
test is-binary: string returns false
test is-binary: list returns false
test where-nested: matches root value
test where-nested: no match returns empty list
test where-nested: finds values in record
test where-nested: finds values in list
test where-nested: finds values by path
test where-nested: finds nested values in mixed structure
test each-nested: maps root value
test each-nested: visits all values in record
test each-nested: visits all values in list
test each-nested: depth matches path length
test each-nested-in-place: transforms nested ints
test each-nested-in-place: identity preserves structure
test each-nested-in-place: transforms by path
test each-nested-in-place: transforms table cells
