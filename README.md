# Print Photos to a Bluetooth Thermal Printer with Next.js and Raspberry Pi

![Photo of the project in action](/wall.jpeg)

This is a very fun project, that uses a thermal printer to print portraits of our guests. It functions as our guest book. ☺️

A small [Next.js](https://nextjs.org) app plus a Raspberry Pi poller that together let
someone snap a photo from a phone browser and have it print on a Bluetooth
thermal printer.

The web app stores each uploaded photo as a "print job" in Vercel Blob storage. A
Raspberry Pi polls the deployed site, downloads the newest image once per job, and
sends it to the printer using ESC/POS raster commands.

## Web app

### Getting started

```bash
npm install
npm run dev
```

Open [http://localhost:3000](http://localhost:3000) — the root redirects to the upload
screen at `/print-photo`.

`/print-photo` lets a user upload an image or take a picture directly from a phone
browser. The page sends the image to `POST /api/print-photo`, which compresses it for
the thermal printer and creates a new print job in Vercel Blob storage.

### Endpoints the Pi polls

- `GET /api/print-photo/latest` — returns the latest print-job metadata
- `GET /api/print-photo/latest/image` — streams the latest uploaded image bytes

### Environment variables

Copy `.env.example` to `.env.local` (local) or set these in Vercel:

- `BLOB_READ_WRITE_TOKEN` — required for persistent image storage
- `PRINT_UPLOAD_MAX_BYTES` — max upload size in bytes (default 15MB)
- `PRINT_IMAGE_WIDTH` — resize width before storing/printing (default 384)
- `PRINT_IMAGE_QUALITY` — JPEG quality for the compressed image (default 55)
- `PRINT_API_KEY` — optional shared secret; when set, the Pi must send it as the
  `x-print-key` header to the `latest` endpoints
- `PRINT_IMAGE_SCRIPT` — optional absolute path to a local Python script if the app is
  self-hosted and should print immediately after upload
- `PYTHON_BIN` — Python executable used for `PRINT_IMAGE_SCRIPT` (default `python3`)

### Deploy

The easiest way to deploy is [Vercel](https://vercel.com/new). Set
`BLOB_READ_WRITE_TOKEN` (and any optional vars above) in the project settings.

## Raspberry Pi poller

The `pi/` folder contains a standalone poller.

- `pi/print_latest_photo.py` — polls the deployed site, downloads each new image once
  per job ID, and prints it over a serial/Bluetooth connection
- `pi/run_printer.sh` — wrapper that loads env vars from `pi/printer.env`, opens the
  Bluetooth printer connection with `rfcomm`, and starts the Python poller
- `pi/printer.env.example` — copy to `pi/printer.env` and fill in your values

### Pi setup

```bash
cd pi
cp printer.env.example printer.env   # then edit PHOTO_API_BASE, PRINT_API_KEY, PRINTER_MAC, ...
python3 -m pip install pyserial pillow
./run_printer.sh
```

Key Pi environment variables (see `pi/printer.env.example` for the full list):

- `PHOTO_API_BASE` — base URL of the deployed web app
- `PRINT_API_KEY` — must match the web app's `PRINT_API_KEY` if set
- `PHOTO_POLL_INTERVAL` — seconds between polls
- `PRINTER_PORT` / `PRINTER_BAUD` / `PRINTER_WIDTH` — serial printer settings
- `PRINTER_MAC` — Bluetooth MAC address used by `rfcomm` to bind the printer
