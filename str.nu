# String operations
# -----------------------------------------------------------------------------

const SHELL_DANGEROUS_CHARS_REGEX: string = '[^a-zA-Z-_.]'
const SHELL_SQ_REPLACEMENTS: record = {
    "'": "'\"'\"'"
}
const SHELL_DQ_REPLACEMENTS: record = {
    '"': "\"'\"'\"",
    '$': "\"'$'\""
}

# input: list of chars in the string
def replace_chars_and_join [
    # <target, replacement>
    mappings: record
]: list<string> -> string {
    each {|s|
        $mappings | get --optional $s | default $s
    } | str join
}

def quote_lang_handlers []: nothing -> list<list<oneof<list<string>, closure>>> { [
    [['shell', 'sh', 'zsh', 'bash', 'csh'] {|s|
        if $s like $SHELL_DANGEROUS_CHARS_REGEX {
            # Has dangerous chars, we should quote this string
            let chars = ($s | split chars --code-points)
            mut sqdc = 0
            mut dqdc: int = 0
            for $c in $chars {
                # Dangerous chars for single-quoted strs
                if $c in $SHELL_SQ_REPLACEMENTS {
                    $sqdc += 1
                }
                # Dangerous chars for double-quoted strs
                if $c in $SHELL_DQ_REPLACEMENTS {
                    $dqdc += 1
                }
            }
            if $dqdc < $sqdc {
                # Should double quote
                '"' + ($chars | replace_chars_and_join $SHELL_DQ_REPLACEMENTS) + '"'
            } else {
                # Should single quote
                "'" + ($chars | replace_chars_and_join  $SHELL_SQ_REPLACEMENTS) + "'"
            }
        } else {
            # No dangerous chars, no need to quote
            $s
        }
    }]
] }
def quote_lang_complete []: nothing -> list<string> {
    quote_lang_handlers | each { first }
}

# Quote strings for use in another language's command syntax.
#
# Accepts a string or list of strings and returns each input quoted only when
# needed for the selected language. For shell-like languages, this prefers
# single or double quotes based on which form requires fewer escapes.
export def quote [
    # Language or language alias to quote for.
    lang: string@quote_lang_complete
]: [
    string -> string
    list<string> -> list<string>
] {
    let str = $in
    for $handler in (quote_lang_handlers) {
        let handler_langs = $handler | first
        let handler_closure = $handler | last
        if $lang in $handler_langs {
            let str_type = ($str | describe)
            return (match $str_type {
                'string' => { do $handler_closure $str }
                'list<string>' => { $str | each {|item| do $handler_closure $item } }
                _ => { error make { msg: $"Input has unknown type: ($str_type)" } }
            })
        }
    }
    error make { msg: $"Unknown language: ($lang)" }
    return
}
