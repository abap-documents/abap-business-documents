CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS invalid_blocks FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA blocks TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    INSERT VALUE #( kind = 'header' cells = VALUE #( ( `Product` ) ) ) INTO TABLE blocks.
    INSERT VALUE #( kind = 'row' cells = VALUE #( ( `Chair` ) ) ) INTO TABLE blocks.
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    INSERT VALUE #( kind = 'row' ) INTO TABLE blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
  ENDMETHOD.

  METHOD invalid_blocks.
    DATA blocks TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    INSERT VALUE #( kind = 'footnote' content = `x` ) INTO TABLE blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    " a paragraph ends the table: the row after it has no header
    blocks = VALUE #(
      ( kind = 'header' cells = VALUE #( ( `Product` ) ) )
      ( kind = 'paragraph' content = `Text` )
      ( kind = 'row' cells = VALUE #( ( `Chair` ) ) ) ).
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
  ENDMETHOD.
ENDCLASS.
