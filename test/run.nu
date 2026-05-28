# Run all test files in the test/ directory.
# Must be run from the repository root: nu test/run.nu

let test_files = ls ($env.CURRENT_FILE | path dirname) | where name =~ 'test_.*\.nu$' | get name

mut passed = 0
mut failed = 0

for file in $test_files {
    let relative = $file | path relative-to (pwd)
    let result = do { nu $file } | complete
    if $result.exit_code == 0 {
        print $"(ansi green)PASS(ansi reset)  ($relative)"
        $passed += 1
    } else {
        print $"(ansi red)FAIL(ansi reset)  ($relative)"
        print ($result.stderr | str trim)
        $failed += 1
    }
}

print ""
print $"($passed) passed, ($failed) failed"

if $failed > 0 { exit 1 }
