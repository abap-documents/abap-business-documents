CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA blocks TYPE zabapdoc_cl_adoc_layout=>ty_blocks.
    APPEND VALUE #( kind = 'header' cells = VALUE #( ( `Product` ) ) ) TO blocks.
    APPEND VALUE #( kind = 'row' cells = VALUE #( ( `Chair` ) ) ) TO blocks.
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
    APPEND VALUE #( kind = 'row' ) TO blocks.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_layout=>valid( blocks ) ).
  ENDMETHOD.
ENDCLASS.
