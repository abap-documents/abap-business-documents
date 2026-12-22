CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS outputs FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD outputs.
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-number = `BIZ123`.
    invoice-t_line[ 1 ]-quantity = 4.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = bundle-invoice-totals-due ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-zpl exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-html exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-svg exp = `*<svg*` ).
    cl_abap_unit_assert=>assert_not_initial( bundle-pdf ).
    cl_abap_unit_assert=>assert_char_cp( act = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ) exp = `*BIZ123*` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_packing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS packing FOR TESTING.
ENDCLASS.
CLASS ltcl_packing IMPLEMENTATION.
  METHOD packing.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    DATA(bytes) = zabapdoc_cl_adoc_business=>print_set( files = bundle stamp = `COPY` ).
    DATA(reader) = NEW zabapdoc_cl_adoc_pdf_reader( bytes ).
    cl_abap_unit_assert=>assert_equals( act = reader->page_count( ) exp = 2 ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_einv=>compare( expected = bundle-invoice actual = parsed ) ).
  ENDMETHOD.
ENDCLASS.
