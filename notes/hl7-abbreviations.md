# HL7 Abbreviations & Reference Guide

## Message Segments

| Abbreviation | Full Name | Description |
|-------------|-----------|-------------|
| MSH | Message Header | Message metadata, sender/receiver info, timestamp |
| PID | Patient Identification | Patient demographics |
| PV1 | Patient Visit | Visit/encounter information |
| ORC | Common Order | Order control information |
| OBX | Observation/Result | Lab results, vital signs, measurements |

---

## Encoding Characters (MSH-2)

| Symbol | Name | Purpose |
|--------|------|---------|
| `^` | Component Separator | Separates sub-components within a field |
| `~` | Repetition Separator | Separates repeating values in same field |
| `\` | Escape Character | Allows literal use of special characters |
| `&` | Subcomponent Separator | Separates sub-sub-components |

---

## HL7 Delimiters

| Character | Name | ASCII | Purpose |
|-----------|------|-------|---------|
| `\|` | Pipe/Segment separator | 124 | Separates segments (MSH, PID, etc.) |
| `^` | Caret/Component separator | 94 | Separates components within a field |
| `~` | Tilde/Repetition separator | 126 | Separates multiple values in one field |
| `\` | Backslash/Escape character | 92 | Escapes special characters |
| `&` | Ampersand/Subcomponent separator | 38 | Separates sub-sub-components |

---

## LOINC (Logical Observation Identifiers Names and Codes)

| Attribute | Description |
|-----------|-------------|
| **Full Name** | Logical Observation Identifiers Names and Codes |
| **Maintained by** | Regenstrief Institute |
| **Purpose** | Universal standard for identifying medical lab observations |
| **Format** | NNNNN-N (e.g., `718-7`) |
| **Scope** | Lab tests, vital signs, clinical measurements |

---

## Common LOINC Codes in Sample Message

| LOINC | Observation | Category |
|-------|-------------|----------|
| 718-7 | Hemoglobin [Mass/volume] in Blood | CBC |
| 789-8 | Erythrocytes (RBC) | CBC |
| 6690-2 | Leukocytes (WBC) | CBC |
| 777-3 | Platelets | CBC |
| 4544-3 | Hematocrit | CBC |
| 787-2 | MCV (Mean Corpuscular Volume) | CBC Indices |
| 785-6 | MCH (Mean Corpuscular Hemoglobin) | CBC Indices |
| 786-4 | MCHC | CBC Indices |
| 21000-5 | RDW (Erythrocyte Distribution Width) | CBC Indices |
| 29463-7 | Body Weight | Vitals |
| 8302-2 | Body Height | Vitals |
| 39156-5 | BMI (Body Mass Index) | Derived |
| 8480-6 | Systolic Blood Pressure | Vitals |
| 8462-4 | Diastolic Blood Pressure | Vitals |
| 8867-4 | Heart Rate | Vitals |
| 9279-1 | Respiratory Rate | Vitals |
| 72514-3 | Pain Severity (0-10) | Assessment |
| 72166-2 | Tobacco Smoking Status NHIS | Social History |

---

## Message Types

| Code | Description |
|------|-------------|
| ORU^R01 | Observation Result Unsolicited |

---

## Common Field Abbreviations

| Abbreviation | Meaning |
|-------------|---------|
| CBC | Complete Blood Count |
| RBC | Red Blood Cell |
| WBC | White Blood Cell |
| MCV | Mean Corpuscular Volume |
| MCH | Mean Corpuscular Hemoglobin |
| MCHC | Mean Corpuscular Hemoglobin Concentration |
| RDW | Red Cell Distribution Width |
| PLT | Platelets |
| HGB | Hemoglobin |
| HCT | Hematocrit |
| BMI | Body Mass Index |
| BP | Blood Pressure |
| HR | Heart Rate |
| RR | Respiratory Rate |
| MR | Medical Record |
| DOB | Date of Birth |
| UUID | Universally Unique Identifier |

---

## Sample Message Breakdown

**Patient:** Milo271 Feil794  
**DOB:** 1983-11-14  
**Visit Date:** 2012-01-23 (Outpatient)  
**Message Date:** 2026-01-12

### Segment Order:
1. MSH (Header)
2. PID (Patient ID)
3. PV1 (Visit Info)
4. ORC (Order Control)
5. OBX x20 (20 Observation Results)