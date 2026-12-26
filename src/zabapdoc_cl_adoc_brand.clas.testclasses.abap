CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS themes FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA(p) = zabapdoc_cl_adoc_brand=>theme( `Classic` ).
    cl_abap_unit_assert=>assert_true( zabapdoc_cl_adoc_brand=>valid( p ) ).
    p-primary = '#12ZZ00'.
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid( p ) ).
    cl_abap_unit_assert=>assert_false( zabapdoc_cl_adoc_brand=>valid_color( `x` ) ).
  ENDMETHOD.

  METHOD themes.
    DATA(names) = VALUE string_table( ( `Classic` ) ( `Modern` ) ( `Industrial` ) ( `Minimal` ) ( `Corporate` ) ).
    LOOP AT names INTO DATA(name).
      cl_abap_unit_assert=>assert_true(
        act = zabapdoc_cl_adoc_brand=>valid( zabapdoc_cl_adoc_brand=>theme( name ) )
        msg = name ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_brand=>theme( `Unknown` ) ).
  ENDMETHOD.
ENDCLASS.
