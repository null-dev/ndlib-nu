export module tmp {
    # Write string or binary input to a newly created temporary file and return
    # the temporary file path.
    @search-terms tempfile temporary write binary bytes
    @example "write a string to a temporary file" { do { let file = ("hello" | tmp to-file); let exists = ($file | path exists); rm $file; $exists } } --result true
    export def to-file []: [
        string -> string
        binary -> string
    ] {
        let input = $in
        let file = (mktemp)

        $input | save --raw --force $file
        $file
    }
}
