CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS other_moves FOR TESTING.
    METHODS repeated_document FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD other_moves.
    " the moves of another source or another line do not count
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    INSERT VALUE #( document = 'I1' source = 'D' line_id = '1' quantity = 3 ) INTO TABLE moves.
    INSERT VALUE #( document = 'I2' source = 'E' line_id = '1' quantity = 1 ) INTO TABLE moves.
    INSERT VALUE #( document = 'I1' source = 'D' line_id = '2' quantity = 1 ) INTO TABLE moves.
    DATA(b) = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_equals( act = b-remaining exp = 2 ).
  ENDMETHOD.

  METHOD scenario.
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    INSERT VALUE #( document = 'I1' source = 'D' line_id = '1' quantity = 3 ) INTO TABLE moves.
    DATA(b) = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_equals( act = b-remaining exp = 2 ).
    INSERT VALUE #( document = 'I2' source = 'D' line_id = '1' quantity = 3 ) INTO TABLE moves.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_false( b-valid ).
  ENDMETHOD.

  METHOD repeated_document.
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    INSERT VALUE #( document = 'I1' source = 'D' line_id = '1' quantity = 1 ) INTO TABLE moves.
    INSERT VALUE #( document = 'I1' source = 'D' line_id = '1' quantity = 1 ) INTO TABLE moves.
    DATA(b) = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_false( b-valid ).
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 0 moves = VALUE #( ) ).
    cl_abap_unit_assert=>assert_false( b-valid ).
  ENDMETHOD.
ENDCLASS.
