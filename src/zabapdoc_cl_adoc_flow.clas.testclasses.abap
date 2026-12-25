CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    APPEND VALUE #( document = 'I1' source = 'D' line_id = '1' quantity = 3 ) TO moves.
    DATA(b) = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_equals( act = b-remaining exp = 2 ).
    APPEND VALUE #( document = 'I2' source = 'D' line_id = '1' quantity = 3 ) TO moves.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_false( b-valid ).
  ENDMETHOD.
ENDCLASS.
