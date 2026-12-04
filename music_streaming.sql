-- ============================================================================
-- MCA DATABASE CASE STUDY: MUSIC STREAMING PLATFORM WITH PLAYLISTS
-- Student Name : Narayan Yadav
-- Roll Number  : 15
-- Class        : MCA
-- DBMS         : PostgreSQL
-- Database Name: music_streaming_db
-- ============================================================================
--
-- DATABASE CREATION INSTRUCTIONS:
-- Run the following commands in psql or terminal before executing this script:
--
--   CREATE DATABASE music_streaming_db;
--   \c music_streaming_db
--
-- Or from the command line:
--   createdb music_streaming_db
--   psql -d music_streaming_db -f music_streaming.sql
-- ============================================================================

-- Clean up existing tables if re-running the script
DROP TABLE IF EXISTS listening_history CASCADE;
DROP TABLE IF EXISTS playlist_songs CASCADE;
DROP TABLE IF EXISTS playlists CASCADE;
DROP TABLE IF EXISTS songs CASCADE;
DROP TABLE IF EXISTS albums CASCADE;
DROP TABLE IF EXISTS artists CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- ============================================================================
-- PART B: TABLE CREATION WITH PRIMARY, CANDIDATE, FOREIGN, COMPOSITE KEYS
--         AND INTEGRITY CONSTRAINTS
-- ============================================================================

-- 1. USERS TABLE
-- Primary Key    : user_id
-- Candidate Keys : username, email (both UNIQUE and NOT NULL)
CREATE TABLE users (
    user_id           SERIAL PRIMARY KEY,
    username          VARCHAR(50)  NOT NULL UNIQUE,
    email             VARCHAR(100) NOT NULL UNIQUE,
    full_name         VARCHAR(100) NOT NULL,
    subscription_plan VARCHAR(20)  NOT NULL DEFAULT 'Free',
    created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_users_plan  CHECK (subscription_plan IN ('Free', 'Premium', 'Family')),
    CONSTRAINT chk_users_email CHECK (email LIKE '%@%.%')
);

-- 2. ARTISTS TABLE
-- Primary Key    : artist_id
-- Candidate Key  : artist_name
CREATE TABLE artists (
    artist_id   SERIAL PRIMARY KEY,
    artist_name VARCHAR(100) NOT NULL UNIQUE,
    country     VARCHAR(60)  NOT NULL,
    genre       VARCHAR(50)  NOT NULL,
    debut_year  INT          NOT NULL,
    CONSTRAINT chk_artists_debut_year
        CHECK (debut_year >= 1900 AND debut_year <= EXTRACT(YEAR FROM CURRENT_DATE))
);

-- 3. ALBUMS TABLE
-- Primary Key    : album_id
-- Candidate Key  : (artist_id, album_title) -- composite candidate key
-- Foreign Key    : artist_id -> artists(artist_id) ON DELETE CASCADE
CREATE TABLE albums (
    album_id     SERIAL PRIMARY KEY,
    artist_id    INT          NOT NULL,
    album_title  VARCHAR(150) NOT NULL,
    release_year INT          NOT NULL,
    label        VARCHAR(100) NOT NULL,
    CONSTRAINT fk_albums_artist
        FOREIGN KEY (artist_id) REFERENCES artists(artist_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_albums_artist_title
        UNIQUE (artist_id, album_title),
    CONSTRAINT chk_albums_release_year
        CHECK (release_year >= 1900 AND release_year <= EXTRACT(YEAR FROM CURRENT_DATE))
);

-- 4. SONGS TABLE
-- Primary Key    : song_id
-- Candidate Keys : isrc_code, (album_id, track_number)
-- Foreign Key    : album_id -> albums(album_id) ON DELETE CASCADE
CREATE TABLE songs (
    song_id          SERIAL PRIMARY KEY,
    album_id         INT          NOT NULL,
    song_title       VARCHAR(150) NOT NULL,
    duration_seconds INT          NOT NULL,
    track_number     INT          NOT NULL,
    isrc_code        VARCHAR(15)  NOT NULL UNIQUE,
    CONSTRAINT fk_songs_album
        FOREIGN KEY (album_id) REFERENCES albums(album_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_songs_album_track
        UNIQUE (album_id, track_number),
    CONSTRAINT chk_songs_duration
        CHECK (duration_seconds > 0 AND duration_seconds <= 3600),
    CONSTRAINT chk_songs_track_number
        CHECK (track_number > 0)
);

-- 5. PLAYLISTS TABLE
-- Primary Key    : playlist_id
-- Candidate Key  : (user_id, playlist_name)
-- Foreign Keys   : user_id -> users(user_id) ON DELETE CASCADE
--                  (playlist_id, featured_song_id) -> playlist_songs(playlist_id, song_id)
--                  [Added below as DEFERRABLE INITIALLY DEFERRED]
CREATE TABLE playlists (
    playlist_id      SERIAL PRIMARY KEY,
    user_id          INT          NOT NULL,
    playlist_name    VARCHAR(100) NOT NULL,
    is_public        BOOLEAN      NOT NULL DEFAULT TRUE,
    featured_song_id INT          NULL,
    created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_playlists_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_playlists_user_name
        UNIQUE (user_id, playlist_name)
);

-- 6. PLAYLIST_SONGS TABLE (Associative Entity resolving M:N between playlists and songs)
-- Composite Primary Key : (playlist_id, song_id)
-- Candidate Key         : (playlist_id, position_in_playlist)
-- Foreign Keys          : playlist_id -> playlists(playlist_id) ON DELETE CASCADE
--                         song_id     -> songs(song_id) ON DELETE CASCADE
CREATE TABLE playlist_songs (
    playlist_id          INT       NOT NULL,
    song_id              INT       NOT NULL,
    position_in_playlist INT       NOT NULL,
    added_at             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_playlist_songs
        PRIMARY KEY (playlist_id, song_id),
    CONSTRAINT fk_playlist_songs_playlist
        FOREIGN KEY (playlist_id) REFERENCES playlists(playlist_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_playlist_songs_song
        FOREIGN KEY (song_id) REFERENCES songs(song_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_playlist_songs_position
        UNIQUE (playlist_id, position_in_playlist),
    CONSTRAINT chk_playlist_songs_position
        CHECK (position_in_playlist > 0)
);

-- DEFERRED COMPOSITE FOREIGN KEY ON PLAYLISTS
-- Business Rule: A playlist's featured song must belong to that same playlist.
-- Because playlist_songs references playlists(playlist_id), creating a playlist
-- with a featured_song_id and then inserting the playlist_songs row in the same
-- transaction requires a DEFERRABLE INITIALLY DEFERRED constraint.
ALTER TABLE playlists
ADD CONSTRAINT fk_playlist_featured_song
    FOREIGN KEY (playlist_id, featured_song_id)
    REFERENCES playlist_songs (playlist_id, song_id)
    ON DELETE NO ACTION
    DEFERRABLE INITIALLY DEFERRED;

-- 7. LISTENING_HISTORY TABLE
-- Primary Key    : history_id
-- Candidate Key  : (user_id, song_id, listened_at)
-- Foreign Keys   : user_id -> users(user_id) ON DELETE CASCADE
--                  song_id -> songs(song_id) ON DELETE RESTRICT (preserves analytics)
CREATE TABLE listening_history (
    history_id            SERIAL PRIMARY KEY,
    user_id               INT         NOT NULL,
    song_id               INT         NOT NULL,
    listened_at           TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    duration_listened_sec INT         NOT NULL,
    device_type           VARCHAR(20) NOT NULL,
    CONSTRAINT fk_history_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_history_song
        FOREIGN KEY (song_id) REFERENCES songs(song_id)
        ON DELETE RESTRICT,
    CONSTRAINT uq_history_user_song_time
        UNIQUE (user_id, song_id, listened_at),
    CONSTRAINT chk_history_duration
        CHECK (duration_listened_sec > 0),
    CONSTRAINT chk_history_device
        CHECK (device_type IN ('Mobile', 'Desktop', 'Web', 'Smart Speaker'))
);

-- ============================================================================
-- SAMPLE DATA INSERTION
-- 5 users, 4 artists, 5 albums, 10 songs, 5 playlists,
-- 15 playlist_songs, 20 listening_history records
-- ============================================================================

-- Insert 5 Users
INSERT INTO users (username, email, full_name, subscription_plan) VALUES
('narayan_y', 'narayan.yadav@example.com', 'Narayan Yadav', 'Premium'),
('ananya_s',  'ananya.sharma@example.com', 'Ananya Sharma', 'Family'),
('rohit_k',   'rohit.kumar@example.com',   'Rohit Kumar',   'Free'),
('priya_m',   'priya.mehta@example.com',   'Priya Mehta',   'Premium'),
('vikram_d',  'vikram.desai@example.com',  'Vikram Desai',  'Free');

-- Insert 4 Artists
INSERT INTO artists (artist_name, country, genre, debut_year) VALUES
('Arijit Singh', 'India',          'Bollywood / Playback', 2011),
('A. R. Rahman', 'India',          'Film Score / Fusion',  1992),
('The Weeknd',   'Canada',         'Pop / R&B',            2010),
('Coldplay',     'United Kingdom', 'Alternative Rock',     1997);

-- Insert 5 Albums
INSERT INTO albums (artist_id, album_title, release_year, label) VALUES
(1, 'Aashiqui 2',     2013, 'T-Series'),
(1, 'Brahmastra',     2022, 'Sony Music India'),
(2, 'Rockstar',       2011, 'T-Series'),
(3, 'After Hours',    2020, 'XO / Republic'),
(4, 'Parachutes',     2000, 'Parlophone');

-- Insert 10 Songs (mix of durations > 240s and <= 240s)
INSERT INTO songs (album_id, song_title, duration_seconds, track_number, isrc_code) VALUES
(1, 'Tum Hi Ho',       262, 1, 'IN-T01-13-00001'),
(1, 'Channa Mereya',   289, 2, 'IN-T01-13-00002'),
(2, 'Kesariya',        268, 1, 'IN-S02-22-00003'),
(3, 'Jai Ho',          222, 1, 'IN-R03-11-00004'),
(3, 'Kun Faya Kun',    470, 2, 'IN-R03-11-00005'),
(4, 'Save Your Tears', 215, 1, 'CA-W04-20-00006'),
(4, 'Blinding Lights', 200, 2, 'CA-W04-20-00007'),
(4, 'Starboy',         230, 3, 'CA-W04-20-00008'),
(5, 'Yellow',          266, 1, 'GB-C05-00-00009'),
(5, 'Fix You',         295, 2, 'GB-C05-00-00010');

-- Insert 5 Playlists and 15 Playlist-Song associations in a single transaction
-- (Demonstrates deferred constraint allowing featured_song_id before playlist_songs insert)
BEGIN;

INSERT INTO playlists (user_id, playlist_name, is_public, featured_song_id) VALUES
(1, 'Morning Vibes',      TRUE,  1),
(2, 'Bollywood Classics', TRUE,  5),
(3, 'Workout Boost',      TRUE,  7),
(4, 'Chill Evenings',     FALSE, 9),
(5, 'Quick Commute',      TRUE,  6);

INSERT INTO playlist_songs (playlist_id, song_id, position_in_playlist) VALUES
-- Playlist 1: Morning Vibes (4 songs: 2 > 240s, 2 <= 240s)
(1, 1, 1),
(1, 4, 2),
(1, 7, 3),
(1, 9, 4),
-- Playlist 2: Bollywood Classics (3 songs: 3 > 240s, 0 <= 240s)
(2, 1, 1),
(2, 2, 2),
(2, 5, 3),
-- Playlist 3: Workout Boost (3 songs: 1 > 240s, 2 <= 240s)
(3, 7, 1),
(3, 8, 2),
(3, 3, 3),
-- Playlist 4: Chill Evenings (3 songs: 2 > 240s, 1 <= 240s)
(4, 9,  1),
(4, 10, 2),
(4, 6,  3),
-- Playlist 5: Quick Commute (2 songs: filtered out by HAVING >= 3 in Q1)
(5, 6, 1),
(5, 7, 2);

COMMIT;

-- Insert 20 Listening History records (designed to include ties for Q2)
-- Play counts:
--   Song 1 (Tum Hi Ho)       : 4 plays -> Rank 1, Dense Rank 1
--   Song 3 (Kesariya)        : 3 plays -> Rank 2, Dense Rank 2
--   Song 7 (Blinding Lights) : 3 plays -> Rank 2, Dense Rank 2 (Tie)
--   Song 5 (Kun Faya Kun)    : 2 plays -> Rank 4, Dense Rank 3
--   Song 8 (Starboy)         : 2 plays -> Rank 4, Dense Rank 3 (Tie)
--   Song 9 (Yellow)          : 2 plays -> Rank 4, Dense Rank 3 (Tie)
--   Song 2 (Channa Mereya)   : 1 play  -> Rank 7, Dense Rank 4
--   Song 4 (Jai Ho)          : 1 play  -> Rank 7, Dense Rank 4
--   Song 6 (Save Your Tears) : 1 play  -> Rank 7, Dense Rank 4
--   Song 10 (Fix You)        : 1 play  -> Rank 7, Dense Rank 4
INSERT INTO listening_history (user_id, song_id, listened_at, duration_listened_sec, device_type) VALUES
(1, 1,  '2026-11-01 08:10:00', 262, 'Mobile'),
(2, 1,  '2026-11-01 09:15:00', 250, 'Desktop'),
(3, 1,  '2026-11-02 10:00:00', 262, 'Web'),
(4, 1,  '2026-11-02 11:30:00', 240, 'Mobile'),
(1, 3,  '2026-11-03 07:45:00', 268, 'Mobile'),
(2, 3,  '2026-11-03 14:20:00', 268, 'Smart Speaker'),
(5, 3,  '2026-11-04 18:05:00', 210, 'Mobile'),
(1, 7,  '2026-11-04 19:00:00', 200, 'Desktop'),
(3, 7,  '2026-11-05 06:30:00', 200, 'Mobile'),
(4, 7,  '2026-11-05 17:45:00', 195, 'Web'),
(2, 5,  '2026-11-06 20:00:00', 470, 'Smart Speaker'),
(4, 5,  '2026-11-06 21:15:00', 450, 'Desktop'),
(3, 8,  '2026-11-07 08:25:00', 230, 'Mobile'),
(5, 8,  '2026-11-07 12:10:00', 225, 'Web'),
(1, 9,  '2026-11-08 22:00:00', 266, 'Desktop'),
(4, 9,  '2026-11-08 22:30:00', 260, 'Mobile'),
(2, 2,  '2026-11-09 15:40:00', 289, 'Mobile'),
(3, 4,  '2026-11-09 16:00:00', 222, 'Web'),
(5, 6,  '2026-11-10 09:05:00', 215, 'Mobile'),
(4, 10, '2026-11-10 23:10:00', 295, 'Smart Speaker');

-- ============================================================================
-- VERIFICATION QUERIES: ROW COUNTS
-- ============================================================================
SELECT 'users'             AS table_name, COUNT(*) AS row_count FROM users
UNION ALL
SELECT 'artists',           COUNT(*) FROM artists
UNION ALL
SELECT 'albums',            COUNT(*) FROM albums
UNION ALL
SELECT 'songs',             COUNT(*) FROM songs
UNION ALL
SELECT 'playlists',         COUNT(*) FROM playlists
UNION ALL
SELECT 'playlist_songs',    COUNT(*) FROM playlist_songs
UNION ALL
SELECT 'listening_history', COUNT(*) FROM listening_history;

-- ============================================================================
-- PART C - QUESTION 1: AGGREGATE FILTER AND HAVING
-- Analyse playlists with at least 3 songs: total songs, songs > 240s,
-- songs <= 240s, and average song duration.
-- ============================================================================
SELECT
    p.playlist_name,
    COUNT(s.song_id)                                        AS total_songs,
    COUNT(*) FILTER (WHERE s.duration_seconds > 240)        AS songs_over_240s,
    COUNT(*) FILTER (WHERE s.duration_seconds <= 240)       AS songs_up_to_240s,
    ROUND(AVG(s.duration_seconds), 2)                       AS avg_duration_sec
FROM playlists p
JOIN playlist_songs ps ON p.playlist_id = ps.playlist_id
JOIN songs s           ON ps.song_id    = s.song_id
GROUP BY p.playlist_id, p.playlist_name
HAVING COUNT(s.song_id) >= 3
ORDER BY total_songs DESC, p.playlist_name;

-- ============================================================================
-- PART C - QUESTION 2: WINDOW FUNCTIONS
-- Rank songs by total listening frequency using COUNT(), OVER(),
-- PARTITION BY, RANK(), and DENSE_RANK().
-- ============================================================================
WITH song_play_counts AS (
    SELECT
        s.song_id,
        s.song_title,
        ar.artist_name,
        COUNT(lh.history_id) AS total_listens
    FROM songs s
    JOIN albums al            ON s.album_id  = al.album_id
    JOIN artists ar           ON al.artist_id = ar.artist_id
    LEFT JOIN listening_history lh ON s.song_id = lh.song_id
    GROUP BY s.song_id, s.song_title, ar.artist_name
)
SELECT
    song_title,
    artist_name,
    total_listens,
    RANK()       OVER (ORDER BY total_listens DESC) AS overall_rank,
    DENSE_RANK() OVER (ORDER BY total_listens DESC) AS overall_dense_rank,
    RANK()       OVER (PARTITION BY artist_name ORDER BY total_listens DESC) AS artist_rank
FROM song_play_counts
ORDER BY overall_rank, artist_name, song_title;

-- ============================================================================
-- PART C - QUESTION 3: TRANSACTIONS WITH DEFERRED CONSTRAINTS
-- Business Rule: A playlist's featured_song_id must belong to that playlist.
-- Constraint: fk_playlist_featured_song DEFERRABLE INITIALLY DEFERRED
-- ============================================================================

-- 3A. SUCCESSFUL TRANSACTION:
-- Insert playlist with featured_song_id = 3 BEFORE inserting (playlist, song)
-- into playlist_songs. Succeeds because checking is deferred until COMMIT.
BEGIN;

INSERT INTO playlists (user_id, playlist_name, is_public, featured_song_id)
VALUES (1, 'Late Night Coding', TRUE, 3);

INSERT INTO playlist_songs (playlist_id, song_id, position_in_playlist)
VALUES
    (currval('playlists_playlist_id_seq'), 3, 1),
    (currval('playlists_playlist_id_seq'), 7, 2);

COMMIT;

-- Verify the newly committed playlist
SELECT playlist_id, playlist_name, featured_song_id
FROM playlists
WHERE playlist_name = 'Late Night Coding';

-- 3B. INVALID TRANSACTION (Demonstrates Deferred Constraint Failure):
-- Insert playlist with featured_song_id = 9, but only add songs 1 and 2.
-- PostgreSQL rejects the transaction at COMMIT and rolls it back.
/*
BEGIN;

INSERT INTO playlists (user_id, playlist_name, is_public, featured_song_id)
VALUES (2, 'Invalid Featured Mix', TRUE, 9);

INSERT INTO playlist_songs (playlist_id, song_id, position_in_playlist)
VALUES
    (currval('playlists_playlist_id_seq'), 1, 1),
    (currval('playlists_playlist_id_seq'), 2, 2);

COMMIT;
-- Expected Error at COMMIT:
-- ERROR: insert or update on table "playlists" violates foreign key constraint "fk_playlist_featured_song"
-- DETAIL: Key (playlist_id, featured_song_id)=(7, 9) is not present in table "playlist_songs".
*/
