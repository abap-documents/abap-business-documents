CLASS zabapdoc_cl_adoc_business DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.


    TYPES: BEGIN OF ty_set,
             invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice,
             xml TYPE xstring,
             pdf TYPE xstring,
             word TYPE xstring,
             html TYPE string,
             zpl TYPE string,
             svg TYPE string,
           END OF ty_set.
    "! Create a packing slip without prices, reusing the calculated invoice lines.
    CLASS-METHODS packing_slip IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING VALUE(result) TYPE xstring.
    "! Assemble a printable bundle of summary and packing slip.
    CLASS-METHODS print_set IMPORTING files TYPE ty_set stamp TYPE string OPTIONAL RETURNING VALUE(result) TYPE xstring.
    CLASS-METHODS render IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING VALUE(result) TYPE ty_set.
ENDCLASS.

CLASS zabapdoc_cl_adoc_business IMPLEMENTATION.
  METHOD render.
    DATA(model) = zabapdoc_cl_adoc_einv=>calculate( invoice ).
    result-invoice = model.
    result-xml = zabapdoc_cl_adoc_einv=>write( invoice = model profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
    DATA(title) = |{ model-number } / { model-buyer-name }|.
    DATA(total) = |{ model-totals-due DECIMALS = 2 NUMBER = RAW } { model-currency }|.
    DATA(pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(layout) = NEW zabapdoc_cl_adoc_pdf_layout( pdf ).
    layout->set_font( font = pdf->font( ) size = 11 ).
    layout->text( `Order summary` )->text( title ).
    DATA(doc) = zabapdoc_cl_adoc_docx=>create( ).
    doc->heading( `Order confirmation` ).
    DATA paragraphs TYPE string_table.
    INSERT title INTO TABLE paragraphs.
    DATA rows TYPE zabapdoc_cl_adoc_html=>ty_t_rows.
    TYPES: BEGIN OF ty_point,
             category TYPE string,
             amount TYPE p LENGTH 16 DECIMALS 2,
           END OF ty_point.
    DATA points TYPE STANDARD TABLE OF ty_point WITH EMPTY KEY.
    LOOP AT model-t_line INTO DATA(item).
      DATA(amount) = |{ item-net_amount DECIMALS = 2 NUMBER = RAW } { model-currency }|.
      DATA(line) = |{ item-id }  { item-name } x { item-quantity STYLE = SIMPLE }  { amount }|.
      layout->text( line ).
      INSERT line INTO TABLE paragraphs.
      INSERT VALUE #( label = item-name value = amount ) INTO TABLE rows.
      INSERT VALUE #( category = item-id amount = item-net_amount ) INTO TABLE points.
    ENDLOOP.
    result-svg = zabapdoc_cl_adoc_chart=>svg( data = points config = VALUE #(
      title = |Net by line / { model-currency }| type = `BAR` category = `CATEGORY`
      t_series = VALUE #( ( field = `AMOUNT` label = `Net` color = `#176657` ) ) ) ).
    DATA(due) = |Amount due { total }|.
    layout->text( due ).
    layout->finish( ).
    result-pdf = pdf->render( ).
    INSERT due INTO TABLE paragraphs.
    LOOP AT paragraphs INTO DATA(part).
      part = replace( val = part sub = `&` with = `&amp;` occ = 0 ).
      part = replace( val = part sub = `<` with = `&lt;` occ = 0 ).
      part = replace( val = part sub = `>` with = `&gt;` occ = 0 ).
      doc->paragraph( part ).
    ENDLOOP.
    result-word = doc->render( ).
    result-html = zabapdoc_cl_adoc_html=>report( title = title introduction = model-seller-name rows = rows footer = due ).
    DATA(label) = zabapdoc_cl_adoc_label=>create( width = 100 height = 50 resolution = 8 ).
    label->text( x = 4 y = 4 height = 4 text = model-number ).
    label->text( x = 4 y = 12 height = 4 text = model-buyer-name ).
    label->barcode( type = `QR` x = 4 y = 20 module = `0.4` data = model-number ).
    result-zpl = label->render( ).
  ENDMETHOD.

  METHOD packing_slip.
    DATA(pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(layout) = NEW zabapdoc_cl_adoc_pdf_layout( pdf ).
    layout->set_font( font = pdf->font( ) size = 11 ).
    layout->text( `Packing slip` )->text( |{ invoice-number } / { invoice-buyer-name }| ).
    DATA rows TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_text_row.
    LOOP AT invoice-t_line INTO DATA(item).
      INSERT VALUE #( ( item-id ) ( item-name ) ( |{ item-quantity STYLE = SIMPLE } { item-unit }| ) ) INTO TABLE rows.
    ENDLOOP.
    layout->table_text( columns = VALUE #( ( title = `ID` ) ( title = `Item` ) ( title = `Quantity` ) ) rows = rows ).
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
  METHOD print_set.
    result = zabapdoc_cl_adoc_pdf=>assemble( sources = VALUE #(
      ( content = files-pdf ) ( content = packing_slip( files-invoice ) ) ) stamp = stamp ).
  ENDMETHOD.
ENDCLASS.
