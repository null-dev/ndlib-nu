# Tests for fs.nu
# Run with: nu test/test_fs.nu
use std/testing *
use std/assert
use ../fs.nu [tmp]

# --- tmp to-file ---

@test
def 'test tmp to-file: creates a file' [] {
    let file = "hello" | tmp to-file
    let exists = $file | path exists
    rm $file
    assert $exists
}

@test
def 'test tmp to-file: returns a string path' [] {
    let file = "hello" | tmp to-file
    let is_string = ($file | describe) == "string"
    rm $file
    assert $is_string
}

@test
def 'test tmp to-file: string content is written correctly' [] {
    let content = "hello, world"
    let file = $content | tmp to-file
    let actual = open --raw $file
    rm $file
    assert equal $actual $content
}

@test
def 'test tmp to-file: binary content is written correctly' [] {
    let content = 0x[DE AD BE EF]
    let file = $content | tmp to-file
    let actual = open --raw $file
    rm $file
    assert equal $actual $content
}

@test
def 'test tmp to-file: empty string creates an empty file' [] {
    let file = "" | tmp to-file
    let actual = open --raw $file
    rm $file
    assert equal $actual ""
}

@test
def 'test tmp to-file: each call creates a distinct file' [] {
    let file1 = "a" | tmp to-file
    let file2 = "b" | tmp to-file
    let distinct = $file1 != $file2
    rm $file1 $file2
    assert $distinct
}

# --- Run all tests ---

test tmp to-file: creates a file
test tmp to-file: returns a string path
test tmp to-file: string content is written correctly
test tmp to-file: binary content is written correctly
test tmp to-file: empty string creates an empty file
test tmp to-file: each call creates a distinct file
