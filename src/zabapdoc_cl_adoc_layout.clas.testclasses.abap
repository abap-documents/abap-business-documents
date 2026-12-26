CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS invalid_blocks FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA blocks TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    DATA temp1 TYPE zabapdoc_cl_adoc_layout=>ty_block.
    CLEAR temp1.
    temp1-kind = 'header'.
    DATA temp4 TYPE string_table.
    CLEAR temp4.
    INSERT `Product` INTO TABLE temp4.
    temp1-cells = temp4.
    INSERT temp1 INTO TABLE blocks.
    DATA temp2 TYPE zabapdoc_cl_adoc_layout=>ty_block.
    CLEAR temp2.
    temp2-kind = 'row'.
    DATA temp6 TYPE string_table.
    CLEAR temp6.
    INSERT `Chair` INTO TABLE temp6.
    temp2-cells = temp6.
    INSERT temp2 INTO TABLE blocks.
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    DATA temp3 TYPE zabapdoc_cl_adoc_layout=>ty_block.
    CLEAR temp3.
    temp3-kind = 'row'.
    INSERT temp3 INTO TABLE blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
  ENDMETHOD.

  METHOD invalid_blocks.
    DATA blocks TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    DATA temp4 TYPE zabapdoc_cl_adoc_layout=>ty_block.
    CLEAR temp4.
    temp4-kind = 'footnote'.
    temp4-content = `x`.
    INSERT temp4 INTO TABLE blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    " a paragraph ends the table: the row after it has no header
    DATA temp5 TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    CLEAR temp5.
    DATA temp6 LIKE LINE OF temp5.
    CLEAR temp6.
    temp6-kind = 'header'.
    DATA temp8 TYPE string_table.
    CLEAR temp8.
    INSERT `Product` INTO TABLE temp8.
    temp6-cells = temp8.
    INSERT temp6 INTO TABLE temp5.
    CLEAR temp6.
    temp6-kind = 'paragraph'.
    temp6-content = `Text`.
    INSERT temp6 INTO TABLE temp5.
    CLEAR temp6.
    temp6-kind = 'row'.
    DATA temp10 TYPE string_table.
    CLEAR temp10.
    INSERT `Chair` INTO TABLE temp10.
    temp6-cells = temp10.
    INSERT temp6 INTO TABLE temp5.
    blocks = temp5.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
  ENDMETHOD.
ENDCLASS.
