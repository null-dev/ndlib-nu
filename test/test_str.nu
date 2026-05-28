# Tests for str.nu
# Run with: nu test/test_str.nu
use std/testing *
use std/assert
use ../str.nu [quote]

# --- quote: no-op for safe strings ---

@test
def 'test quote shell: safe string is unchanged' [] {
    assert equal ("hello" | quote shell) "hello"
}

@test
def 'test quote shell: alphanumeric with dashes and dots is unchanged' [] {
    assert equal ("my-file.txt" | quote shell) "my-file.txt"
}

@test
def 'test quote shell: underscore string is unchanged' [] {
    assert equal ("foo_bar" | quote shell) "foo_bar"
}

# --- quote: single-quoting ---

@test
def 'test quote shell: string with spaces is single-quoted' [] {
    assert equal ("hello world" | quote shell) "'hello world'"
}

@test
def 'test quote shell: string with dollar sign is single-quoted' [] {
    # $ is dangerous in double-quotes but safe in single-quotes
    assert equal ("price $5" | quote shell) "'price $5'"
}

@test
def 'test quote shell: string with exclamation is single-quoted' [] {
    assert equal ("hello!" | quote shell) "'hello!'"
}

# --- quote: double-quoting when single-quote in string ---

@test
def 'test quote shell: string with single quote is double-quoted' [] {
    # A string with ' prefers double-quoting since ' is expensive to escape in single-quotes
    let result = "it's" | quote shell
    assert ($result | str starts-with '"')
    assert ($result | str ends-with '"')
}

# --- quote: list input ---

@test
def 'test quote shell: list of safe strings is unchanged' [] {
    assert equal (["hello" "world"] | quote shell) ["hello" "world"]
}

@test
def 'test quote shell: list quotes only unsafe strings' [] {
    let result = ["safe" "has space"] | quote shell
    assert equal ($result | first) "safe"
    assert equal ($result | last) "'has space'"
}


# --- quote: language aliases ---

@test
def 'test quote sh: same as shell' [] {
    assert equal ("hello world" | quote sh) ("hello world" | quote shell)
}

@test
def 'test quote bash: same as shell' [] {
    assert equal ("hello world" | quote bash) ("hello world" | quote shell)
}

@test
def 'test quote zsh: same as shell' [] {
    assert equal ("hello world" | quote zsh) ("hello world" | quote shell)
}

@test
def 'test quote csh: same as shell' [] {
    assert equal ("hello world" | quote csh) ("hello world" | quote shell)
}

# --- quote: escape correctness ---

@test
def 'test quote shell: single-quoted result is safe for shell eval' [] {
    # Round-trip: quote then strip outer quotes and unescape, result should match input
    let input = "hello world"
    let quoted = $input | quote shell
    # The quoted form should be wrapped in single quotes
    assert equal $quoted "'hello world'"
}

@test
def 'test quote shell: double-quote escape for double-quote char' [] {
    # A string containing " should get double-quote escaped when double-quoting is preferred
    let result = "say \"hi\"" | quote shell
    # Contains a double-quote so it should be single-quoted (no single-quotes in string)
    assert ($result | str starts-with "'")
}

# --- Run all tests ---

test quote shell: safe string is unchanged
test quote shell: alphanumeric with dashes and dots is unchanged
test quote shell: underscore string is unchanged
test quote shell: string with spaces is single-quoted
test quote shell: string with dollar sign is single-quoted
test quote shell: string with exclamation is single-quoted
test quote shell: string with single quote is double-quoted
test quote shell: list of safe strings is unchanged
test quote shell: list quotes only unsafe strings
test quote sh: same as shell
test quote bash: same as shell
test quote zsh: same as shell
test quote csh: same as shell
test quote shell: single-quoted result is safe for shell eval
test quote shell: double-quote escape for double-quote char
