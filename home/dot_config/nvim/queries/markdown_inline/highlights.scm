;; extends

; Hide the backslash of an escape like `\_`, so `service\_registry` reads as
; `service_registry` wherever markdown is concealed (LSP hover floats: ty
; escapes every underscore in a docstring). The escaped character stays.
((backslash_escape) @conceal
  (#offset! @conceal 0 0 0 -1)
  (#set! conceal ""))
