# Music Streaming Platform with Playlists — PostgreSQL DBMS Case Study

A relational database design and PostgreSQL implementation for a **Music Streaming Platform with Playlists**, built as an MCA Database Management Systems (DBMS) case study.

- **Student Name:** Narayan Yadav  
- **Roll Number:** 15  
- **Class:** MCA  
- **Database Name:** `music_streaming_db`  
- **DBMS:** PostgreSQL (verified on PostgreSQL 18.6)

---

## Overview

This project models a music streaming platform using **7 normalized tables in Boyce-Codd Normal Form (BCNF)** and demonstrates key PostgreSQL capabilities:

- Primary Keys, Candidate Keys (`UNIQUE` + `NOT NULL`), Foreign Keys, and Composite Keys
- Domain & Referential Integrity (`CHECK`, `NOT NULL`, `ON DELETE CASCADE`, `ON DELETE RESTRICT`, `ON DELETE NO ACTION`)
- Associative entity (`playlist_songs`) resolving the Many-to-Many (M:N) relationship between playlists and songs
- **Q1:** Playlist analytics using aggregate `COUNT()`, `AVG()`, `FILTER`, `GROUP BY`, and `HAVING`
- **Q2:** Song popularity ranking using Window Functions (`RANK()`, `DENSE_RANK()`, `OVER()`, `PARTITION BY`)
- **Q3:** Transactions with a **`DEFERRABLE INITIALLY DEFERRED`** composite foreign key enforcing that a playlist's featured song must belong to that same playlist

---

## Project Structure

```text
Music_Streaming_Platform/
├── README.md
├── music_streaming.sql          # Complete executable PostgreSQL script (DDL, sample data, Q1–Q3)
├── ER_Diagram.png               # Entity-Relationship diagram (BCNF, keys, cardinalities, participation)
├── Project_Report.docx          # Formal MCA case study report with embedded screenshots
└── Screenshots/
    ├── Table_Creation.png
    ├── Sample_Data.png
    ├── Q1_Aggregate.png
    ├── Q2_Window_Function.png
    ├── Q3_Success.png
    ├── Q3_Failure.png
    └── Constraint_Verification.png
```

---

## ER Diagram

![Entity-Relationship Diagram](./ER_Diagram.png)

---

## Database Schema Summary (BCNF)

| Table | Primary Key | Candidate Key(s) | Foreign Key(s) | Sample Rows |
| :--- | :--- | :--- | :--- | :---: |
| `users` | `user_id` | `username`, `email` | — | 5 |
| `artists` | `artist_id` | `artist_name` | — | 4 |
| `albums` | `album_id` | `(artist_id, album_title)` | `artist_id → artists(artist_id)` (`CASCADE`) | 5 |
| `songs` | `song_id` | `isrc_code`, `(album_id, track_number)` | `album_id → albums(album_id)` (`CASCADE`) | 10 |
| `playlists` | `playlist_id` | `(user_id, playlist_name)` | `user_id → users(user_id)` (`CASCADE`); `(playlist_id, featured_song_id) → playlist_songs(playlist_id, song_id)` (`DEFERRABLE INITIALLY DEFERRED`) | 5 (+1 in Q3) |
| `playlist_songs` | `(playlist_id, song_id)` | `(playlist_id, position_in_playlist)` | `playlist_id → playlists(playlist_id)` (`CASCADE`); `song_id → songs(song_id)` (`CASCADE`) | 15 (+2 in Q3) |
| `listening_history` | `history_id` | `(user_id, song_id, listened_at)` | `user_id → users(user_id)` (`CASCADE`); `song_id → songs(song_id)` (`RESTRICT`) | 20 |

---

## How to Run

### Prerequisites
- PostgreSQL installed and running locally (`psql` and `createdb` available in `PATH`).

### Setup & Execution
```bash
# 1. Create the database
createdb music_streaming_db

# 2. Execute the complete SQL script (creates tables, inserts sample data, runs Q1, Q2, and Q3A)
psql -d music_streaming_db -v ON_ERROR_STOP=1 -f music_streaming.sql
```

*(Optional)* To test the **Q3B invalid deferred transaction** (which intentionally fails at `COMMIT` and rolls back):
```sql
BEGIN;
INSERT INTO playlists (user_id, playlist_name, is_public, featured_song_id)
VALUES (2, 'Invalid Featured Mix', TRUE, 9);

INSERT INTO playlist_songs (playlist_id, song_id, position_in_playlist)
VALUES
    (currval('playlists_playlist_id_seq'), 1, 1),
    (currval('playlists_playlist_id_seq'), 2, 2);
COMMIT;
-- Fails at COMMIT with foreign key violation on fk_playlist_featured_song
```

---

## Key SQL Queries Included (Part C)

1. **Q1 — Aggregate `FILTER` and `HAVING`:** Analyses playlists with at least 3 songs, showing total songs, count of songs `> 240s`, count of songs `<= 240s`, and average song duration.
2. **Q2 — Window Functions:** Ranks songs by listening count using `COUNT()`, `RANK()`, `DENSE_RANK()`, and `RANK() OVER (PARTITION BY artist_name ...)` with intentional ties to highlight `RANK` vs. `DENSE_RANK`.
3. **Q3 — Deferred Constraint Transactions:** Demonstrates both a successful deferred commit (`Late Night Coding`) and an aborted/rolled-back commit (`Invalid Featured Mix`) enforced by `fk_playlist_featured_song`.

---

## Evaluation Rubric Coverage (20 Marks)

- **Part A – ER Model & Database Design (3 Marks):** `ER_Diagram.png` & `Project_Report.docx`
- **Part B – Tables, Keys & Constraints (6 Marks):** `music_streaming.sql` & verification screenshots
- **Part C – SQL Queries & Live Outputs (8 Marks):** `music_streaming.sql` & `Screenshots/Q1–Q3`
