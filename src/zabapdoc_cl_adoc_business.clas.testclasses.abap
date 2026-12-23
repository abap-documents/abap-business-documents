CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS outputs FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD outputs.
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-number = `BIZ123`.
    FIELD-SYMBOLS <temp1> LIKE LINE OF invoice-t_line.
    DATA temp2 LIKE sy-tabix.
    temp2 = sy-tabix.
    READ TABLE invoice-t_line INDEX 1 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp1>-quantity = 4.
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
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
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    DATA bytes TYPE xstring.
    bytes = zabapdoc_cl_adoc_business=>print_set( files = bundle stamp = `COPY` ).
    DATA reader TYPE REF TO zabapdoc_cl_adoc_pdf_reader.
    CREATE OBJECT reader TYPE zabapdoc_cl_adoc_pdf_reader EXPORTING CONTENT = bytes.
    cl_abap_unit_assert=>assert_equals( act = reader->page_count( ) exp = 2 ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_einv=>compare( expected = bundle-invoice actual = parsed ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_process DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS roundtrip FOR TESTING.
ENDCLASS.
CLASS ltcl_process IMPLEMENTATION.
  METHOD roundtrip.
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    doc = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    FIELD-SYMBOLS <temp3> LIKE LINE OF doc-items.
    DATA temp4 LIKE sy-tabix.
    temp4 = sy-tabix.
    READ TABLE doc-items INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp3>-quantity = '1.50'.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv brand = zabapdoc_cl_adoc_brand=>theme( `Modern` ) ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    files-invoice-totals-gross_total = 1.
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    doc-kind = 'QUOTE'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-xml ).
    cl_abap_unit_assert=>assert_char_cp( act = files-html exp = `*Quotation*` ).
    doc-kind = 'DELIVERY'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-word ).
    cl_abap_unit_assert=>assert_not_initial( files-pdf ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_successor DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS successor FOR TESTING.
ENDCLASS.
CLASS ltcl_successor IMPLEMENTATION.
  METHOD successor.
    DATA src TYPE zabapdoc_cl_adoc_business=>ty_document.
    src = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    src-kind = 'QUOTE'.
    DATA next_doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    next_doc = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-19' ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-reference exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-items exp = src-items ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>successor( source = src kind = 'CREDIT' number = 'C1' ) ).
    DATA out TYPE zabapdoc_cl_adoc_business=>ty_set.
    out = zabapdoc_cl_adoc_business=>compose( src ).
    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( out-html CS 'Quotation total' ).
    cl_abap_unit_assert=>assert_true( temp1 ).
  ENDMETHOD.
ENDCLASS.
