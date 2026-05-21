# Claude Code · Working with this repo

Vegeu `.claude/instructions.md` per al detall complet.

## TL;DR per a Claude Code

Aquest repositori és el **currículum operatiu de la Matriu** (TeamTowers SOS V11).

**Abans de crear qualsevol fitxer MD nou:**

1. Llegir `_schema.md` (definició dels camps obligatoris per tipus)
2. Veure un exemple del tipus que vols crear:
   - Domini → `domains/d01-vna-mapping.md`
   - Competència → `competencies/c-01.1-identify-vna-roles.md`
   - Skill-seed → `skill-seeds/s-vna-role-extractor.md`
   - SOP → `sops/sop-entrevistar-per-rols.md`
3. Crear l'MD seguint el patró
4. Executar `python3 build.py` per validar
5. Si surten errors (no warnings) — corregir-los

## Convencions críticas

- **IDs en kebab-case ASCII** sense accents ni espais
- **Status sempre comença a `draft`** — només una CoP humana pot promocionar
- **No duplicar entre frontmatter i cos prosòdic**
- **Català per al cos pedagògic, anglès per als IDs i camps tècnics**
- **No esborrar fitxers** sense confirmació explícita
- **No inventar agents `@agent_*`** que no estiguin documentats

## Quan demanar clarificació

Si l'usuari demana "afegeix una nova skill/competència" però no especifica
els refs (quin domini, quin agent, quina CoP), **demana primer**. Una
peça mal arrelada al currículum genera deute tècnic visible amb el build.
