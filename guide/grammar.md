# Grammar
> The main rules of the syntax, for people who write tools.

A rule is written `name = parts`. Text in double quotes stands as shown. `a | b` means either, `[ a ]` means `a` or nothing, and `{ a }` means `a` any number of times. `NL` is the end of a line.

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
```

## Literals

```grammar
integer = digits | "0x" hexdigits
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
          | number_type [ "of" unit_expr ] [ "in" name ]
          | "[" Type ";" length "]" | "[" Type ";" ".." length "]"
          | "dma" "[" Type ";" length "]"
          | "(" Type "," Type { "," Type } ")"
          | "(" [ Type { "," Type } ] ")" "->" Type
          | "bool" | "text" | "addr" | "none" | "never"
type_arg = Type | integer | quantity | name | unit_expr
length = integer | name
unit_expr = name { "per" name }
```

## Choices

```grammar
choice = "choice" [ "?" expr ] "->" Type "{" NL { case NL } "}"
case = TypeName [ "=" integer ] | TypeName ":" Type [ "?" expr ] | TypeName "?" range
```

## Records

```grammar
record = "record" [ "of" Type ] "{" NL { name [ ":" Type ] [ "?" expr ] NL } "}"
record_value = TypeName "{" field_init { "," field_init } [ "," ] "}"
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
fname = name | TypeName "::" name
params = param { "," param } [ "," ]
param = [ "change" | "take" | "copy" ] name ":" Type
body = "->" expr | block [ claims ]
block = "{" NL { statement NL } "}"
statement = local | pattern_bind | assignment | expr | when | for | "ret" [ expr ]
```

## Claims

```grammar
claims = "$" "{" NL { entry NL } "}"
```

## Expressions

```grammar
expr = literal | name | path | call | expr "." name | expr "[" expr "]"
     | "(" expr "," expr { "," expr } ")" | "[" [ expr { "," expr } ] "]" | record_value
     | "-" expr | "not" expr | expr binop expr | expr "as" Type | expr ".." expr
     | "ref" place | when | wait | "(" expr ")"
path = module_path "::" name | TypeName "::" name
call = ( name | path ) "(" [ arg { "," arg } ] ")"
arg = expr | Type | lambda
lambda = "(" [ pattern { "," pattern } ] ")" "->" expr
```

## Branches and patterns

```grammar
when = "when" expr "{" NL { row NL } "}"
row = pattern [ "if" expr ] "->" ( expr | assignment | block )
pattern = literal | literal ".." literal | TypeName | TypeName "(" pattern ")"
        | name | "^" name | "_" | "(" pattern "," pattern { "," pattern } ")"
        | TypeName "{" name { "," name } "}" | "[" [ array_items ] "]"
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
         [ "after" flag { "or" flag } ] [ "checksum" name ] [ "length" name ]
flag = [ "not" ] field_path
position = "at" ( "byte" | "bit" ) integer [ "width" integer ]
access = "read" | "write" | "acknowledge" | "consume"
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
```

## Generators

```grammar
generator = name "(" gparam { "," gparam } ")" "=" "code" block
gparam = name ":" ( "name" | "type" | Type )
generator_call = "~" name "(" arg { "," arg } ")"
```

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
