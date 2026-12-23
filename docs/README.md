# iRadio Corporation documents

- `iRadio-Corporation-User-Guide.pdf` - how to use the site, the admin panel and the app.
- `iRadio-Corporation-Technology-Stack.pdf` - backend, frontend, YouTube integration, Flutter app and the APK/AAB/IPA build pipeline.

Both PDFs are generated from the HTML in `source/`:

```bash
google-chrome --headless --no-sandbox --no-pdf-header-footer \
  --print-to-pdf=docs/iRadio-Corporation-User-Guide.pdf \
  --virtual-time-budget=6000 "file://$PWD/docs/source/user-guide.html"
```

Edit the HTML, re-run the command, commit the PDF.
