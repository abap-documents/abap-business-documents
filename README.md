# abap-business-documents

Business document set.

## Installation

Install these dependencies with abapGit first. Use matching 702 branches on older systems.

- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/8d5f9558a381cf601a88dcc8733a0f4a401def79)
- [abap-pdf](https://github.com/abap-documents/abap-pdf/tree/e4b918752381bdd4ea283829914822ae45dd4fc0)
- [abap-docx](https://github.com/abap-documents/abap-docx/tree/6813948e2051dcefb9c0873291912280f9da9371)
- [abap-html](https://github.com/abap-documents/abap-html/tree/f4c97b0579137a8d8363ec6bec93580a8a43a1ac)
- [abap-label](https://github.com/abap-documents/abap-label/tree/a22376e385583a120bd48c4e82f8418d00efd640)
- [abap-chart](https://github.com/abap-documents/abap-chart/tree/3531e529f6742a1d894c6ad9f6565269aecc8028)

Install this repository in its own package. Run `npm ci && npm test` for Standard and Cloud syntax and transpiled unit tests. CI also checks a downport. SAP activation, output devices and live services remain unverified.

## One order, six outputs

```abap
DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
DATA(files) = zabapdoc_cl_adoc_business=>render( invoice ).
DATA(findings) = zabapdoc_cl_adoc_einv=>validate( files-xml ).
```

Supply your own complete invoice, including parties, terms and lines. The result holds the recalculated invoice, XRechnung XML, a PDF summary, Word confirmation, HTML body, QR shipping label and an SVG chart of line amounts. Line amounts are net. The amount due includes adjustments and taxes. The PDF summary is not a tax invoice. Check validation findings before delivery. Use short printable names and identifiers for the label and standard PDF fonts.
