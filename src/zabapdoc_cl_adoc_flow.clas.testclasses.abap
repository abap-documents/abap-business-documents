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
    DATA temp1 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp1.
    temp1-document = 'I1'.
    temp1-source = 'D'.
    temp1-line_id = '1'.
    temp1-quantity = 3.
    INSERT temp1 INTO TABLE moves.
    DATA temp2 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp2.
    temp2-document = 'I2'.
    temp2-source = 'E'.
    temp2-line_id = '1'.
    temp2-quantity = 1.
    INSERT temp2 INTO TABLE moves.
    DATA temp3 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp3.
    temp3-document = 'I1'.
    temp3-source = 'D'.
    temp3-line_id = '2'.
    temp3-quantity = 1.
    INSERT temp3 INTO TABLE moves.
    DATA b TYPE zabapdoc_cl_adoc_flow=>ty_balance.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_equals( act = b-remaining exp = 2 ).
  ENDMETHOD.

  METHOD scenario.
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    DATA temp4 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp4.
    temp4-document = 'I1'.
    temp4-source = 'D'.
    temp4-line_id = '1'.
    temp4-quantity = 3.
    INSERT temp4 INTO TABLE moves.
    DATA b TYPE zabapdoc_cl_adoc_flow=>ty_balance.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_equals( act = b-remaining exp = 2 ).
    DATA temp5 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp5.
    temp5-document = 'I2'.
    temp5-source = 'D'.
    temp5-line_id = '1'.
    temp5-quantity = 3.
    INSERT temp5 INTO TABLE moves.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_false( b-valid ).
  ENDMETHOD.

  METHOD repeated_document.
    DATA moves TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    DATA temp6 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp6.
    temp6-document = 'I1'.
    temp6-source = 'D'.
    temp6-line_id = '1'.
    temp6-quantity = 1.
    INSERT temp6 INTO TABLE moves.
    DATA temp7 TYPE zabapdoc_cl_adoc_flow=>ty_move.
    CLEAR temp7.
    temp7-document = 'I1'.
    temp7-source = 'D'.
    temp7-line_id = '1'.
    temp7-quantity = 1.
    INSERT temp7 INTO TABLE moves.
    DATA b TYPE zabapdoc_cl_adoc_flow=>ty_balance.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 5 moves = moves ).
    cl_abap_unit_assert=>assert_false( b-valid ).
    DATA temp8 TYPE zabapdoc_cl_adoc_flow=>ty_moves.
    CLEAR temp8.
    b = zabapdoc_cl_adoc_flow=>balance( source = `D` line_id = `1` capacity = 0 moves = temp8 ).
    cl_abap_unit_assert=>assert_false( b-valid ).
  ENDMETHOD.
ENDCLASS.
