CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA(p) = zabapdoc_cl_adoc_brand=>theme( `Classic` ).
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_brand=>valid( p ) ).
    p-primary = '#12ZZ00'.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid( p ) ).
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid_color( `x` ) ).
  ENDMETHOD.
ENDCLASS.
