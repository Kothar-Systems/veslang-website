# Grammar
> The whole syntax as rules, for people who write tools.

A rule is written `name = parts`. Text in double quotes stands as shown. `a | b` means either, `[ a ]` means `a` or nothing, and `{ a }` means `a` any number of times. `NL` is the end of a line, and blank lines count as part of it. Inside `( )`, `[ ]` and the braces of a record value the end of a line means nothing.

Every listing of this guide that builds follows these rules. A script checks that each time the site changes.

## Files and modules

```grammar
file = { NL } { doc_tag NL } ( module_decl | { item } )
module_decl = "module" module_path "{" NL { use_decl NL } { item } "}" NL
module_path = TypeName { "::" TypeName }
use_decl = "use" module_path
item = { doc_tag NL } ( value_decl | placement | type_decl | function | reactor | raw_interrupt
       | connect | extern_c | reserve | unit_decl | frame_decl | check | generator
       | generator_call | use_decl | pattern_bind ) NL
```

## Names

```grammar
name = lower { lower | digit | "_" }
field_path = name { "." name }
TypeName = upper { letter | digit }
letter = lower | upper
```

`lower` is a letter from a to z, `upper` one from A to Z, and `digit` one of 0 to 9. A name is never one of the [keywords](keywords.html). Two digits in a `TypeName` may have `_` between them, as in `LinuxX86_64`.

## Literals

```grammar
literal = integer | decimal | quantity | text | "true" | "false"
number = [ "-" ] ( integer | decimal | quantity )
range = number ".." number
integer = digits | "0x" hexdigits
hexdigits = hexdigit { hexdigit | "_" hexdigit }
hexdigit = digit | "A" | "B" | "C" | "D" | "E" | "F" | "a" | "b" | "c" | "d" | "e" | "f"
digits = digit { digit | "_" digit }
decimal = digits "." digits [ power ] | digits power
power = "e" [ "-" ] digits
quantity = ( integer | decimal ) suffix
suffix = "s" | "ms" | "us" | "KiB" | "MiB" | "uJ"
text = '"' { character | "{" [ module_path "::" ] field_path "}" } '"'
```

## Values

```grammar
value_decl = [ "var" ] name ":" Type [ "=" expr ] [ claims ]
local = [ "var" ] name [ ":" Type ] "=" expr
pattern_bind = pattern "=" expr
assignment = place "=" expr
place = name { "." name | "[" expr "]" }
placement = name ":" Type "at" integer [ claims ]
```

Outside a function a `pattern_bind` takes a tuple, record or array pattern only.

## Types

```grammar
type_decl = "type" TypeName [ type_params ] ":" type_base [ "?" expr ] [ claims ]
type_params = "<" type_param { "," type_param } ">"
type_param = TypeName [ ":" ( "frame" | "unit" ) ] | name ":" Type
type_base = Type | choice | record | layout | journal
Type = [ "untrusted" | "secret" | "atomic" ] core_type
core_type = [ module_path "::" ] TypeName [ "<" type_arg { "," type_arg } ">" ] [ "in" TypeName ]
          | "fresh" "<" Type "," quantity ">"
          | number_type [ "of" unit_expr ] [ "in" name ]
          | "[" Type ";" length "]" | "[" Type ";" ".." length "]"
          | "dma" "[" Type ";" length "]"
          | "(" Type "," Type { "," Type } ")"
          | "(" [ Type { "," Type } ] ")" "->" Type
          | "bool" | "text" | "addr" | "none" | "never" | splice
number_type = "u8" | "u16" | "u32" | "u64" | "usize" | "i8" | "i16" | "i32" | "i64" | "isize"
            | "f32" | "f64" | "fixed32" | "fraction16" | "fraction32" | "vector3"
type_arg = path | Type | integer | quantity | name | unit_expr
length = integer | name
unit_expr = name { "per" name }
```

## Choices

```grammar
choice = "choice" [ "?" expr ] "->" Type "{" NL { case NL } "}"
case = TypeName [ "=" integer ] | TypeName ":" Type [ "?" expr ] | TypeName "?" range
case_value = [ module_path "::" ] TypeName [ "(" [ expr ] ")" ]
```

## Records

```grammar
record = "record" [ "of" Type ] "{" NL { name [ ":" Type ] [ "?" expr ] NL } "}"
record_value = [ module_path "::" ] TypeName "{" [ NL ] field_init { "," [ NL ] field_init } [ "," ] [ NL ] "}"
field_init = name "=" expr
```

## Units and frames

```grammar
unit_decl = "unit" name
frame_decl = "frame" name
```

## Functions

```grammar
function = fname "(" [ params ] ")" "=" Type [ "?" expr ] [ "!" expr ] body
fname = name | TypeName "::" name | splice
params = param { "," param } [ "," ]
param = [ "change" | "take" | "copy" ] name ":" Type
body = "->" expr | block [ claims ]
block = "{" NL { statement NL } "}"
statement = local | pattern_bind | assignment | expr | asm
```

## Claims

```grammar
claims = "$" "{" NL { entry NL } "}"
entry = word { word | integer | quantity | text } { "," word }
word = name | TypeName | keyword
```

[Claims](claims.html) lists every entry.

## Expressions

```grammar
expr = literal | name | path | call | expr "." name | expr "[" expr "]"
     | "(" expr "," expr { "," expr } ")" | "[" [ expr { "," expr } [ "," ] ] "]" | record_value
     | "-" expr | "not" expr | expr binop expr | expr "as" Type | expr ".." expr
     | "ref" place | when | wait | for | "ret" [ expr ] | quote | splice | case_value
     | "none" | "(" expr ")"
binop = "*" | "/" | "%" | "*%" | "*|" | "+" | "-" | "+%" | "-%" | "+|" | "-|"
      | "==" | "!=" | "<" | "<=" | ">" | ">=" | "and" | "or" | "&" | "|" | "^" | "<<" | ">>"
path = module_path "::" name | TypeName "::" name
call = ( name | path ) "(" [ arg { "," arg } [ "," ] ] ")"
arg = expr | Type | lambda
lambda = "(" [ pattern { "," pattern } ] ")" "->" expr
```

[Operators](operators.html) has the order in which they bind.

## Branches and patterns

```grammar
when = "when" expr "{" NL { row NL } "}"
row = pattern [ "if" expr ] "->" ( expr | assignment | block )
pattern = number | range | "true" | "false" | case_path | case_path "(" pattern ")"
        | name | "^" name | "_" | "(" pattern "," pattern { "," pattern } ")"
        | case_path "{" name { "," name } "}" | "[" [ array_items ] "]"
case_path = [ module_path "::" ] TypeName
array_items = pattern { "," pattern } [ "," ".." [ name ] ] | ".." [ name ] { "," pattern }
```

## For

```grammar
for = "for" pattern "in" expr [ "," ( "reduce" name ":" Type "=" expr | "collect" ) ] block
```

## Wait

```grammar
wait = "wait" expr "within" integer "cycles"
```

## Layouts

```grammar
layout = "layout" "{" NL { lfield NL } "}" [ "states" "{" NL { TypeName "?" expr NL } "}" ]
lfield = { doc_tag NL } name ":" Type [ "big" | "little" ] [ position ] { access }
         [ "after" flag { "or" flag } ] [ "checksum" name [ "from" name ] ]
         [ "length" name [ "*" integer ] [ "+" integer ] [ "-" integer ] ]
flag = [ "not" ] field_path
position = "at" ( "byte" | "bit" ) integer [ "width" integer ]
access = "read" | "write" | "acknowledge" [ "0" ] | "consume"
```

## Reactors and interrupts

```grammar
reactor = "reactor" TypeName "{" NL { member NL } { reaction NL } "}"
member = { doc_tag NL } ( "owns" name ":" Type "=" expr
       | [ "ghost" ] "var" name ":" Type [ "=" expr ]
       | ( "input" | "output" ) name ":" Type
       | "?" expr )
reaction = { doc_tag NL } "on" trigger block [ claims ]
trigger = "start" | "every" quantity | "interrupt" name | "input" name "(" pattern ")"
        | "dma" ( "half" | "full" ) name "(" name ")"
raw_interrupt = "interrupt" name block [ claims ]
connect = "connect" TypeName "." name "->" TypeName "." name
```

## Journals

```grammar
journal = "journal" "in" name "version" integer "{" NL { jfield NL } { migration NL } "}"
jfield = name ":" Type "=" expr
migration = "migrate" "from" integer "{" NL { "old" name ":" Type NL } { assignment NL } "}"
```

## Registers and assembly

```grammar
reserve = "reserve" register [ "as" name ":" Type ]
asm = "asm" "touches" touched { "," touched } "{" NL { asm_line NL } "}"
touched = register | "memory"
asm_line = line
register = name
```

An `asm_line` is a label with a colon, or an instruction as the assembler of the processor writes it.

## Generators

```grammar
generator = name "(" gparam { "," gparam } ")" "=" "code" block
gparam = name ":" ( "name" | "type" | Type )
generator_call = "~" name "(" arg { "," arg } ")"
quote = "quote" "{" [ NL ] ( { item } | statement { NL statement } ) [ NL ] "}"
splice = "~" ( name | "(" expr ")" )
```

A splice stands for a name, a type, an expression or a whole line of the code in a `quote`.

## Checks

```grammar
check = "check" expr | "check" "for" "every" name ":" Type { "," name ":" Type } "{" expr "}"
```

## C

```grammar
extern_c = "extern" "c" text "{" NL { c_function NL } "}"
c_function = name "(" [ params ] ")" "=" Type claims
```

## Documentation

```grammar
doc_tag = ( "@module" | "@type" | "@function" | "@doc" ) [ NL ] '"""' [ NL ] { line NL } '"""'
```
