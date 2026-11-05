# Skill Claude Code untuk repo ini

Claude Code memuat setiap folder di sini sebagai skill proyek saat bekerja di repo ini. Folder ini tidak dipakai oleh Hermes; skill Hermes ada di `hermes/skills/`.

Daftar ini sudah diseleksi supaya tidak ada skill yang dobel. Skill dokumen (`docx`, `pdf`, `pptx`, `xlsx`), `skill-creator`, dan `claude-api` sengaja tidak disertakan karena versi bawaan Claude Code lebih baru.

## Sumber dan lisensi

| Skill | Sumber | Lisensi |
|---|---|---|
| academy-guide, algorithmic-art, brand-guidelines, canvas-design, discernment-nudge, doc-coauthoring, frontend-design, internal-comms, mcp-builder, slack-gif-creator, theme-factory, web-artifacts-builder, webapp-testing | [anthropics/skills](https://github.com/anthropics/skills) | Apache 2.0 (`LICENSE.txt` di tiap folder) |
| deploy-to-vercel, vercel-cli-with-tokens, vercel-composition-patterns, vercel-optimize, vercel-react-best-practices, vercel-react-native-skills, vercel-react-view-transitions, web-design-guidelines, writing-guidelines | [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | MIT |
| find-skills | [vercel-labs/skills](https://github.com/vercel-labs/skills) | MIT |

Versi persis yang dipasang tercatat di `skills-lock.json`.

## Perubahan dari aslinya

Setiap `SKILL.md` diberi terjemahan Bahasa Indonesia:

- `description` di frontmatter: teks Inggris asli tetap utuh, lalu ditambah ` | [ID] <terjemahan>` selama totalnya masih di bawah 1.024 karakter (batas spesifikasi Agent Skills).
- Di awal isi: blok `Ringkasan (Bahasa Indonesia)` dan catatan agar Claude menjawab dalam bahasa pengguna.

Instruksi, skrip, dan berkas pendukung lainnya tidak diubah.

## Memperbarui

```bash
npx skills update
```

Pembaruan akan menimpa terjemahan; tambahkan lagi setelahnya bila perlu.
