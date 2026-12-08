;; extends

(class_declaration
  (type_identifier) @declared)

(object_declaration
  (type_identifier) @declared)

(property_declaration
  (variable_declaration
    (simple_identifier) @declared))

(class_parameter
  (simple_identifier) @variable.parameter)

(navigation_suffix
  "." @operator)

":" @operator
