# -----------------------------------------------------------------------------
#  tests/contre_verification/tables/sha256_r_base.R : SHA-256 (FIPS 180-4) en
#  R base, exemplaire unique des scripts hors CI de ce dossier (issue #290)
#
#  Défini ici seulement : sha256(octets) rend l'empreinte, 64 chiffres
#  hexadécimaux en minuscules, d'un vecteur d'octets (raw). Sourcé, dans
#  l'environnement du script appelant (source(local = TRUE)), par
#  assembler_tgf05_tgh05.R, assembler_table_unique_2024.R,
#  releves_couche_texte_table_unique_2024.R et controles_coherence_generation.R,
#  qui le cherchent à côté d'eux (chemin de --file=). Aucun outil externe,
#  aucune horloge, aucun aléa. Corps repris à l'identique des quatre copies
#  que portait chaque script (octets de la fonction inchangés).
#
#  Épinglé au champ Empreintes-fichiers de chaque fichier de provenance qui
#  cite l'un de ces scripts : convention (chaque provenance se vérifie seule
#  par sha256sum -c ; ADR 0018, points 3.2 et 3.3), non une règle du contrôle.
#  tests/controles/tables_embarquees.R vérifie les empreintes écrites (c) et
#  exige seulement que le fichier soit cité par une provenance au moins (a).
#  Vérification : sha256(charToRaw("abc")) rend
#  ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad, valeur de
#  sha256sum (GNU coreutils) sur les mêmes octets.
# -----------------------------------------------------------------------------

# --- SHA-256 (FIPS 180-4) en R base ------------------------------------------
# Mots de 32 bits en double (exacts) ; opérations bit à bit sur deux moitiés de
# 16 bits (bitwAnd et bitwXor travaillent sur des entiers signés).
sha256 <- function(octets) {
  M32 <- 4294967296
  et <- function(a, b) bitwAnd(a %/% 65536, b %/% 65536) * 65536 + bitwAnd(a %% 65536, b %% 65536)
  oux <- function(a, b) bitwXor(a %/% 65536, b %/% 65536) * 65536 + bitwXor(a %% 65536, b %% 65536)
  non <- function(a) M32 - 1 - a
  rotd <- function(x, n) x %/% 2^n + (x %% 2^n) * 2^(32 - n)
  K <- c(0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
         0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
         0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
         0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
         0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
         0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
         0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
         0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2)
  H <- c(0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19)
  n <- length(octets)
  bits <- 8 * n
  long <- as.raw((bits %/% 256^(7:0)) %% 256)
  m <- as.integer(c(octets, as.raw(0x80), raw((55 - n) %% 64), long))
  for (b in seq_len(length(m) %/% 64) - 1L) {
    o <- m[b * 64 + 1:64]
    W <- numeric(64)
    W[1:16] <- o[seq(1, 64, 4)] * 16777216 + o[seq(2, 64, 4)] * 65536 + o[seq(3, 64, 4)] * 256 + o[seq(4, 64, 4)]
    for (t in 17:64) {
      s0 <- oux(oux(rotd(W[t - 15], 7), rotd(W[t - 15], 18)), W[t - 15] %/% 8)
      s1 <- oux(oux(rotd(W[t - 2], 17), rotd(W[t - 2], 19)), W[t - 2] %/% 1024)
      W[t] <- (W[t - 16] + s0 + W[t - 7] + s1) %% M32
    }
    a <- H[1]; bb <- H[2]; cc <- H[3]; d <- H[4]; e <- H[5]; f <- H[6]; g <- H[7]; h <- H[8]
    for (t in 1:64) {
      S1 <- oux(oux(rotd(e, 6), rotd(e, 11)), rotd(e, 25))
      ch <- oux(et(e, f), et(non(e), g))
      t1 <- (h + S1 + ch + K[t] + W[t]) %% M32
      S0 <- oux(oux(rotd(a, 2), rotd(a, 13)), rotd(a, 22))
      maj <- oux(oux(et(a, bb), et(a, cc)), et(bb, cc))
      t2 <- (S0 + maj) %% M32
      h <- g; g <- f; f <- e; e <- (d + t1) %% M32
      d <- cc; cc <- bb; bb <- a; a <- (t1 + t2) %% M32
    }
    H <- (H + c(a, bb, cc, d, e, f, g, h)) %% M32
  }
  paste(sprintf("%04x%04x", as.integer(H %/% 65536), as.integer(H %% 65536)), collapse = "")
}
