# Run with Docker

Build a Docker image that has DITA-OT, Typst, and the plug-in, so that you need to install only [Docker](https://docs.docker.com/get-started/get-docker/).

## Build the image

1. Save this as `Dockerfile` in an empty directory:

   ```dockerfile
   FROM ghcr.io/dita-ot/dita-ot:4.4.2
   COPY --from=ghcr.io/typst/typst:0.15.1 /bin/typst /usr/local/bin/typst
   RUN dita install https://github.com/jelovirt/com.elovirta.typst/releases/download/0.1.0/com.elovirta.typst-0.1.0.zip
   ```

2. In that directory, build the image:

   ```shell
   docker build -t dita-ot-typst .
   ```

The image works on x86-64 and ARM64 processors.

## Publish a document

Run the image in the directory that contains your DITA files:

```shell
docker run -it --rm -v "$PWD":/src -w /src dita-ot-typst \
  --input=book.ditamap --format=typst --output=out
```

The PDF file is written to the `out` directory.

| Option | Purpose |
|---|---|
| `-it` | Shows the output as it is written, and lets you stop the process with Ctrl+C. Leave it out in scripts and CI. |
| `--rm` | Removes the container after the run. |
| `-v "$PWD":/src` | Makes the current directory available in the container as `/src`. Files outside the directory are not available. |
| `-w /src` | Makes `/src` the working directory, so that you can use relative paths for the input and output. |

Everything after the image name is an option of the `dita` command. See [Parameters](parameters.md).

On Linux, if DITA-OT can't create the output directory, add `--user "$(id -u):$(id -g)"` before the image name. The container then writes files as your user.

## Use a template

Save the template in the current directory. In the command, start its path with `/src`, which is the name of the directory in the container:

```shell
docker run -it --rm -v "$PWD":/src -w /src dita-ot-typst \
  --input=book.ditamap --format=typst --output=out --typst.template=/src/template.typ
```

## Add fonts

The image doesn't have the fonts of your computer. If your template uses other fonts than those in Typst, put the font files in a `fonts` directory next to `Dockerfile`, and add this line to the end of `Dockerfile`:

```dockerfile
COPY fonts/ /usr/local/share/fonts/
```

Then build the image again. To list the available fonts, run:

```shell
docker run --rm --entrypoint typst dita-ot-typst fonts
```
