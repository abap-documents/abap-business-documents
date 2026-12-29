CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS themes FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA p TYPE zabapdoc_cl_adoc_brand=>ty_profile.
    p = zabapdoc_cl_adoc_brand=>theme( `Classic` ).
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_brand=>valid( p ) ).
    p-primary = '#12ZZ00'.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid( p ) ).
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid_color( `x` ) ).
  ENDMETHOD.

  METHOD themes.
    DATA temp1 TYPE string_table.
    CLEAR temp1.
    INSERT `Classic` INTO TABLE temp1.
    INSERT `Modern` INTO TABLE temp1.
    INSERT `Industrial` INTO TABLE temp1.
    INSERT `Minimal` INTO TABLE temp1.
    INSERT `Corporate` INTO TABLE temp1.
    DATA names LIKE temp1.
    names = temp1.
    DATA name LIKE LINE OF names.
    LOOP AT names INTO name.
      cl_abap_unit_assert=>assert_true(
        act = zabapdoc_cl_adoc_brand=>valid( zabapdoc_cl_adoc_brand=>theme( name ) )
        msg = name ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_brand=>theme( `Unknown` ) ).
  ENDMETHOD.
ENDCLASS.
