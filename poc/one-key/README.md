# One key across seven builds

Code Morphing Software (CMS) verifies a firmware update with DSA-1024 against a 160-bit q, the size
DSA pairs with SHA-1, using a public key stored in the CMS image itself. Seven builds spanning 4.1.7 to 4.5.2 hold the same p, q, g and y,
byte for byte, so a container signed for one part is accepted by every other part. The private half
is not in the image, and the 3.0.9 build carries a different key of the same shape.
[The never-rotated signing key](../../vulnerabilities/README.md#never-rotated-signing-key-low) is
rated low and names the seven builds.

`one-key` shows that on images you supply, and it takes no address: the builds put the key in
different places, so it finds the four bignum descriptors by their shape and re-derives the DSA
group relations — p and q prime, q dividing p-1, g of order q modulo p — from the bytes it read.
Images are opened read-only.

## Running it

One image prints the four parameters, each with the CMS address it was read from and its
significant bit count:

```sh
$ python3 poc/one-key/one-key img/cms-4.4.1.image
```

```text
img/cms-4.4.1.image
  descriptor table at 0x182c28, image base 0x000000
  p  at 0x182a94  1024 bits
     0x97ea1ec35746ea5ccd3df5d9d7838a8d57c7fd3d252d95427cd7f46bc1bbd558d5dc1132ba93143727a5161a3e26f9bd944704f6ad59da5ea7dd4dea6b985f7c6cf8262417ac212d52710f4c4e632c695a0efeb23759d1209ca89ca98837deaaefa7c532d1878a88c847b8371c0babcc3be17578d274dbb21f56e6deb3d10305
  q  at 0x182b14   160 bits
     0x800f502a4020e2fb2a2a828d490c4fb5f4af9b9b
  g  at 0x182b28  1019 bits
     0x6f57fd008c06fcefe5293567ebf7aaaf34b8e95230de987338269d053c917588b9bd8932703677a54e79fa646fe45edb4d59e0d8253ff9aa82d4472579a9031790d8fbf66f99fca6cf2a70475736e260dd8a6058371c4f320563d69e38d5c091d21ee59a5c69b9983ce915086e4d0520c2b97734f31df79ec1c65ca539d3c00
  y  at 0x182ba8  1022 bits
     0x325f5733da83a88ea53ca90660c0630046fe7c793090fbcd945fdb48e1f44ccb49b3f66ec6976a67d06152d6b3b06a388e9a6c5046f0548205e94ed3402a94c8dede45274c5440891a30ba0e94562981cbe53e41591f14bbe49899227c84688bbe098fe9c22fb1dfb653e6b47aa660e19ced8406e194cc94698d7055f3b1a938
  group relations: p prime yes, q prime yes, q divides p-1 yes, 1 < g < p yes, g^q mod p == 1 yes, 1 < y < p yes
```

Two or more images get compared parameter by parameter. Each image still prints its block; the
last six lines are the comparison:

```sh
$ python3 poc/one-key/one-key img/*.image | tail -6
```

```text
7 images carry a key; comparing the four parameters
  p  identical in all 7
  q  identical in all 7
  g  identical in all 7
  y  identical in all 7
one key: a container signed against it verifies on every image above
```

Those seven images are the 4.1.7, 4.2.6, 4.3.4, 4.4.0, 4.4.1, 62.0.1-4.4.0 and 4.5.2 builds, whose
descriptor tables sit at six different addresses between `0x175390` and `0x189fe0`. In the 4.5.2
build the verifier forms that address as a 32-bit immediate [[`key-table.asm`](key-table.asm)], so
nothing outside the image chooses which key is read.

A parameter that differs is named and its distinct values are printed under the images holding each
one. An image with no key is named too:

```sh
$ python3 poc/one-key/one-key img/edited.image
$ echo $?
```

```text
img/edited.image
  no key found: no key-shaped descriptor table in this image

no key found in 1 of 1 image(s): img/edited.image
1
```

Exit status is 0 when every image yielded a key and the four parameters agree, 1 otherwise, and 2
when the arguments are wrong.

Images come with or without their leading load padding, and both forms report the same CMS
addresses: `data` in a descriptor holds a load address, and the offset between that and the file is
solved out of the table's geometry. The `image base` line gives that offset — subtract it from
an address for a file offset.

## Annotated listings

- [`key-table.asm`](key-table.asm): Reads the signature key's descriptor table at a constant address and compares two of its length fields

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
