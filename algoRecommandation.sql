-- Pour éviter les erreurs de préparation
DEALLOCATE ALL;

-- Suppression des vues si elles existent déjà avec CASCADE pour gérer les dépendances
DROP VIEW IF EXISTS Similar_Reactions CASCADE;
DROP VIEW IF EXISTS Similar_Interests CASCADE;
DROP VIEW IF EXISTS Similar_Consultations CASCADE;
DROP VIEW IF EXISTS Similar_Total CASCADE;
DROP VIEW IF EXISTS Reactions_Publications CASCADE;
DROP VIEW IF EXISTS Publications_Consulted CASCADE;
DROP VIEW IF EXISTS Recommended_Publications CASCADE;
DROP VIEW IF EXISTS Reactions_Films CASCADE;
DROP VIEW IF EXISTS Consulted_Publications_Films CASCADE;
DROP VIEW IF EXISTS Event_Programs_Films CASCADE;
DROP VIEW IF EXISTS Keyword_Genres CASCADE;
DROP VIEW IF EXISTS Genre_Films CASCADE;
DROP VIEW IF EXISTS Recommended_Films CASCADE;
DROP VIEW IF EXISTS Reactions_Series CASCADE;
DROP VIEW IF EXISTS Consulted_Publications_Series CASCADE;
DROP VIEW IF EXISTS Genre_Series CASCADE;
DROP VIEW IF EXISTS Recommended_Series CASCADE;
DROP VIEW IF EXISTS Reactions_Events CASCADE;
DROP VIEW IF EXISTS Consulted_Publications_Events CASCADE;
DROP VIEW IF EXISTS Interested_Events CASCADE;
DROP VIEW IF EXISTS Recommended_Events CASCADE;
DROP VIEW IF EXISTS Interests_Follow CASCADE;


----- Début de l'algorithme de recommandation -----

-- On cherche les utilisateurs avec des intérêts similaires (par rapport aux mêmes réactions/consultations de publications, aux memês intérets/participations aux évenements et à leurs relations de suivi)

-- On crée une vue qui contient les utilisateurs qui ont réagi aux mêmes publications
CREATE VIEW Similar_Reactions AS
SELECT r1.utilisateur_id AS user1, r2.utilisateur_id AS user2, COUNT(*) AS common_reactions
FROM Reactions r1
JOIN Reactions r2 ON r1.publication_id = r2.publication_id
WHERE r1.utilisateur_id <> r2.utilisateur_id
GROUP BY r1.utilisateur_id, r2.utilisateur_id
HAVING COUNT(*) > 0;

PREPARE Similar_Reactions_User(INT) AS
SELECT * FROM Similar_Reactions
WHERE user1 = $1;


-- On crée une vue qui contient les utilisateurs qui sont intéressés ou qui ont participés aux mêmes événements
CREATE VIEW Similar_Interests AS
SELECT ie1.utilisateur_id AS user1, ie2.utilisateur_id AS user2, COUNT(*) AS common_events
FROM InteretsEvenements ie1
JOIN InteretsEvenements ie2 ON ie1.evenement_id = ie2.evenement_id
WHERE ie1.utilisateur_id <> ie2.utilisateur_id
GROUP BY ie1.utilisateur_id, ie2.utilisateur_id
HAVING COUNT(*) > 0;

PREPARE Similar_Interests_User(INT) AS
SELECT * FROM Similar_Interests
WHERE user1 = $1;


-- On crée une vue qui contient les utilisateurs qui ont consulté les memes publications
CREATE VIEW Similar_Consultations AS
SELECT c1.utilisateur_id AS user1, c2.utilisateur_id AS user2, COUNT(*) AS common_consultations
FROM Consultations c1
JOIN Consultations c2 ON c1.publication_id = c2.publication_id
WHERE c1.utilisateur_id <> c2.utilisateur_id
GROUP BY c1.utilisateur_id, c2.utilisateur_id
HAVING COUNT(*) > 0;


PREPARE Similar_Consultations_User(INT) AS
SELECT * FROM Similar_Consultations
WHERE user1 = $1;


-- On crée une vue qui contient les utilisateurs qui suivent un autre utilisateur (donc qui sont interessé par lui)
CREATE VIEW Interests_Follow AS
SELECT su.utilisateur_id AS user1, su.utilisateur_suivi_id AS user2, COUNT(*) AS follow
FROM SuivisUtilisateurs su
GROUP BY su.utilisateur_id, su.utilisateur_suivi_id
HAVING COUNT(*) > 0;

PREPARE Interests_Follow_User(INT) AS
SELECT * FROM Interests_Follow
WHERE user1 = $1;


-- On crée une vue qui contient les utilisateurs similaires triés par similarité totale décroissante
CREATE VIEW Similar_Total AS
SELECT users.user1, users.user2,
    COALESCE(sr.common_reactions, 0) + COALESCE(si.common_events, 0) + COALESCE(sc.common_consultations, 0) + COALESCE(ifo.follow, 0) AS total_similarity
FROM (
    SELECT DISTINCT user1, user2 FROM Similar_Reactions
    UNION
    SELECT DISTINCT user1, user2 FROM Similar_Interests
    UNION
    SELECT DISTINCT user1, user2 FROM Similar_Consultations
    UNION
    SELECT DISTINCT user1, user2 FROM Interests_Follow) users
LEFT JOIN Similar_Reactions sr ON users.user1 = sr.user1 AND users.user2 = sr.user2
LEFT JOIN Similar_Interests si ON users.user1 = si.user1 AND users.user2 = si.user2
LEFT JOIN Similar_Consultations sc ON users.user1 = sc.user1 AND users.user2 = sc.user2
LEFT JOIN Interests_Follow ifo ON users.user1 = ifo.user1 AND users.user2 = ifo.user2
ORDER BY total_similarity DESC;

PREPARE Similar_Total_User(INT) AS
SELECT * FROM Similar_Total
WHERE user1 = $1;


----- Recommandation Publication :
-- Vue qui contient les réactions positives et négatives aux publications
-- Cette vue sera réutilisée à chaque fois pour les différents types de publications
CREATE VIEW Reactions_Publications AS
SELECT r.utilisateur_id, r.publication_id,
    SUM(CASE WHEN tr.nom IN ('like', 'love', 'interested', 'curious', 'wow') THEN 1 ELSE 0 END) AS positive_count,
    SUM(CASE WHEN tr.nom IN ('dislike', 'angry', 'disappointed') THEN 1 ELSE 0 END) AS negative_count
FROM Reactions r
JOIN TypesReactions tr ON r.type_id = tr.type_id
GROUP BY r.utilisateur_id, r.publication_id;

PREPARE Reactions_Publications_User(INT) AS
SELECT * FROM Reactions_Publications
WHERE utilisateur_id = $1;

-- Vue pour obtenir les publications consultées par des utilisateurs similaires
CREATE VIEW Publications_Consulted AS
SELECT c.utilisateur_id, c.publication_id, COUNT(*) AS consultation_count
FROM Consultations c
GROUP BY c.utilisateur_id, c.publication_id;

PREPARE Publications_Consulted_User(INT) AS
SELECT * FROM Publications_Consulted
WHERE utilisateur_id = $1;

-- Vue qui combine tout les filtres pour calculer un score de recommandations
CREATE VIEW Recommended_Publications AS
SELECT st.user1 AS utilisateur_id, p.publication_id, p.titre,
    (COALESCE(CAST(rp.positive_count AS numeric), 0) 
     - COALESCE(CAST(rp.negative_count AS numeric), 0) 
     + COALESCE(CAST(pc.consultation_count AS numeric), 0)) 
     * CAST(st.total_similarity AS numeric) AS recommendation_score
FROM Similar_Total st
LEFT JOIN Reactions_Publications rp ON st.user2 = rp.utilisateur_id
LEFT JOIN Publications_Consulted pc ON st.user2 = pc.utilisateur_id AND rp.publication_id = pc.publication_id
JOIN Publications p ON rp.publication_id = p.publication_id OR pc.publication_id = p.publication_id
LEFT JOIN Consultations c ON st.user1 = c.utilisateur_id AND p.publication_id = c.publication_id
WHERE st.total_similarity > 0 AND c.publication_id IS NULL -- publication_id IS NULL pour avoir seulement les publications que l'utilisateur n'as pas encore consultés
GROUP BY st.user1, p.publication_id, p.titre, st.total_similarity, recommendation_score
ORDER BY st.user1, recommendation_score DESC;

-- Requête préparée pour obtenir les 5 publications recommandées pour un utilisateur avec les plus grands scores (positifs uniquement)
PREPARE Recommended_Publications_User(INT, INT) AS
SELECT * FROM Recommended_Publications
WHERE utilisateur_id = $1 AND recommendation_score > 0
ORDER BY recommendation_score DESC
LIMIT $2;


----- Recommandation Films :

-- Vue pour obtenir les réactions positives et négatives aux films liés aux publications
CREATE VIEW Reactions_Films AS
SELECT rp.utilisateur_id, pf.film_id, SUM(rp.positive_count) AS positive_count, SUM(rp.negative_count) AS negative_count
FROM PublicationsFilms pf
JOIN Reactions_Publications rp ON pf.publication_id = rp.publication_id
GROUP BY rp.utilisateur_id, pf.film_id;

PREPARE Reactions_Films_User(INT) AS
SELECT * FROM Reactions_Films
WHERE utilisateur_id = $1;


-- Vue pour obtenir les films associés aux publications consultées
CREATE VIEW Consulted_Publications_Films AS
SELECT c.utilisateur_id, pf.film_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsFilms pf ON c.publication_id = pf.publication_id
GROUP BY c.utilisateur_id, pf.film_id;

PREPARE Consulted_Publications_Films_User(INT) AS
SELECT * FROM Consulted_Publications_Films
WHERE utilisateur_id = $1;

-- Vue pour obtenir les films qui sont passés dans un évenement auquel l'utilisateur a participé
CREATE VIEW Event_Programs_Films AS
SELECT ie.utilisateur_id, pe.film_id, COUNT(*) AS program_count
FROM InteretsEvenements ie
JOIN ProgrammeEvenements pe ON ie.evenement_id = pe.evenement_id
GROUP BY ie.utilisateur_id, pe.film_id;

PREPARE Event_Programs_Films_User(INT) AS
SELECT * FROM Event_Programs_Films
WHERE utilisateur_id = $1;

-- Vue pour obtenir les genres les plus intéressents en fonction des mots clés recherchés par l'utilisateur
-- Cette vue sera aussi utilisée pour les recommandations de séries
CREATE VIEW Keyword_Genres AS
SELECT r.utilisateur_id, g.genre_id, COUNT(*) AS keyword_count
FROM Recherches r
JOIN MotsCles mc ON r.mot_cle_id = mc.mot_cle_id
JOIN MotsClesGenres mcg ON mc.mot_cle_id = mcg.mot_cle_id
JOIN Genres g ON mcg.genre_id = g.genre_id
GROUP BY r.utilisateur_id, g.genre_id;

PREPARE Keyword_Genres_User(INT) AS
SELECT * FROM Keyword_Genres
WHERE utilisateur_id = $1;

-- Vue pour obtenir les films associés aux genres recherchés
CREATE VIEW Genre_Films AS
SELECT kg.utilisateur_id, f.film_id, COUNT(*) AS genre_count
FROM Keyword_Genres kg
JOIN Genres g ON kg.genre_id = g.genre_id
JOIN SousGenres sg ON sg.genre_id = g.genre_id
JOIN SousGenresProductions sgp ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Films f ON f.production_id = sgp.production_id
GROUP BY kg.utilisateur_id, f.film_id;

PREPARE Genre_Films_User(INT) AS
SELECT * FROM Genre_Films
WHERE utilisateur_id = $1;

-- Vue pour calculer le score de recommandation pour les films grace aux vues précédentes
CREATE VIEW Recommended_Films AS
SELECT st.user1 AS utilisateur_id, f.film_id, p.titre,
    (COALESCE(CAST(rf.positive_count AS numeric), 0) - COALESCE(CAST(rf.negative_count AS numeric), 0)
     + COALESCE(CAST(cpf.consultation_count AS numeric), 0) 
     + COALESCE(CAST(epf.program_count AS numeric), 0) 
     + COALESCE(CAST(gf.genre_count AS numeric), 0)) 
     * CAST(st.total_similarity AS numeric) AS recommendation_score
FROM Similar_Total st
LEFT JOIN Reactions_Films rf ON st.user2 = rf.utilisateur_id
LEFT JOIN Consulted_Publications_Films cpf ON st.user2 = cpf.utilisateur_id AND rf.film_id = cpf.film_id
LEFT JOIN Event_Programs_Films epf ON st.user2 = epf.utilisateur_id AND rf.film_id = epf.film_id
LEFT JOIN Genre_Films gf ON st.user2 = gf.utilisateur_id AND rf.film_id = gf.film_id
JOIN Films f ON rf.film_id = f.film_id
JOIN Productions p ON p.production_id = f.production_id
WHERE st.total_similarity > 0
GROUP BY st.user1, f.film_id, p.titre, st.total_similarity, recommendation_score
ORDER BY st.user1, recommendation_score DESC;

-- Requête préparée pour obtenir les 5 films recommandées pour un utilisateur avec les plus grands scores (positifs uniquement)
PREPARE Recommended_Films_User(INT, INT) AS
SELECT * FROM Recommended_Films
WHERE utilisateur_id = $1 AND recommendation_score > 0
ORDER BY recommendation_score DESC
LIMIT $2;



--- Recommandation Séries :

-- Vue pour obtenir les réactions positives et négatives aux séries liés aux publications
CREATE VIEW Reactions_Series AS
SELECT rp.utilisateur_id, ps.serie_id, SUM(rp.positive_count) AS positive_count, SUM(rp.negative_count) AS negative_count
FROM PublicationsSeries ps
JOIN Reactions_Publications rp ON ps.publication_id = rp.publication_id
GROUP BY rp.utilisateur_id, ps.serie_id;

PREPARE Reactions_Series_User(INT) AS
SELECT * FROM Reactions_Series
WHERE utilisateur_id = $1;

-- Vue pour obtenir les séries associés aux publications consultées
CREATE VIEW Consulted_Publications_Series AS
SELECT c.utilisateur_id, ps.serie_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsSeries ps ON c.publication_id = ps.publication_id
GROUP BY c.utilisateur_id, ps.serie_id;

PREPARE Consulted_Publications_Series_User(INT) AS
SELECT * FROM Consulted_Publications_Series
WHERE utilisateur_id = $1;

-- Vue pour obtenir les séries associés aux genres recherchés
CREATE VIEW Genre_Series AS
SELECT kg.utilisateur_id, s.serie_id, COUNT(*) AS genre_count
FROM Keyword_Genres kg
JOIN Genres g ON kg.genre_id = g.genre_id
JOIN SousGenres sg ON sg.genre_id = g.genre_id
JOIN SousGenresProductions sgp ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Series s ON s.production_id = sgp.production_id
GROUP BY kg.utilisateur_id, s.serie_id;

PREPARE Genre_Series_User(INT) AS
SELECT * FROM Genre_Series
WHERE utilisateur_id = $1;

-- Vue pour calculer le score de recommandation pour les séries grace aux vues précédentes
CREATE VIEW Recommended_Series AS
SELECT st.user1 AS utilisateur_id, s.serie_id, p.titre,
    (COALESCE(CAST(rs.positive_count AS numeric), 0) - COALESCE(CAST(rs.negative_count AS numeric), 0) 
     + COALESCE(CAST(cps.consultation_count AS numeric), 0) 
     + COALESCE(CAST(gs.genre_count AS numeric), 0)) 
     * CAST(st.total_similarity AS numeric) AS recommendation_score
FROM Similar_Total st
LEFT JOIN Reactions_Series rs ON st.user2 = rs.utilisateur_id
LEFT JOIN Consulted_Publications_Series cps ON st.user2 = cps.utilisateur_id AND rs.serie_id = cps.serie_id
LEFT JOIN Genre_Series gs ON st.user2 = gs.utilisateur_id AND rs.serie_id = gs.serie_id
JOIN Series s ON rs.serie_id = s.serie_id
JOIN Productions p ON p.production_id = s.production_id
WHERE st.total_similarity > 0
GROUP BY st.user1, s.serie_id, p.titre, st.total_similarity, recommendation_score
ORDER BY st.user1, recommendation_score DESC;

-- Requête préparée pour obtenir les 5 séries recommandées pour un utilisateur avec les plus grands scores (positifs uniquement)
PREPARE Recommended_Series_User(INT, INT) AS
SELECT * FROM Recommended_Series
WHERE utilisateur_id = $1 AND recommendation_score > 0
ORDER BY recommendation_score DESC
LIMIT $2;



-- Recommandation d'évenements : 

-- Vue pour obtenir les réactions positives et négatives aux évenements liés aux publications
CREATE VIEW Reactions_Events AS
SELECT rp.utilisateur_id, pe.evenement_id, SUM(rp.positive_count) AS positive_count, SUM(rp.negative_count) AS negative_count
FROM PublicationsEvenements pe
JOIN Reactions_Publications rp ON pe.publication_id = rp.publication_id
GROUP BY rp.utilisateur_id, pe.evenement_id;

PREPARE Reactions_Events_User(INT) AS
SELECT * FROM Reactions_Events
WHERE utilisateur_id = $1;

-- Vue pour obtenir les évenements associés aux publications consultées
CREATE VIEW Consulted_Publications_Events AS
SELECT c.utilisateur_id, pe.evenement_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsEvenements pe ON c.publication_id = pe.publication_id
GROUP BY c.utilisateur_id, pe.evenement_id;

PREPARE Consulted_Publications_Events_User(INT) AS
SELECT * FROM Consulted_Publications_Events
WHERE utilisateur_id = $1;

-- Vue pour obtenir les évenements pour lesquels l'utilisateur est intéressé/ à participé
CREATE VIEW Interested_Events AS
SELECT ie.utilisateur_id, ie.evenement_id, COUNT(*) AS participation_count
FROM InteretsEvenements ie
GROUP BY ie.utilisateur_id, ie.evenement_id;

PREPARE Interested_Events_User(INT) AS
SELECT * FROM Interested_Events
WHERE utilisateur_id = $1;

-- Vue pour calculer le score de recommandation pour les évenements grace aux vues précédentes
CREATE VIEW Recommended_Events AS
SELECT st.user1 AS utilisateur_id, e.evenement_id, e.nom,
    (COALESCE(CAST(re.positive_count AS numeric), 0) - COALESCE(CAST(re.negative_count AS numeric), 0) 
     + COALESCE(CAST(cpe.consultation_count AS numeric), 0) 
     + COALESCE(CAST(ie.participation_count AS numeric), 0)) 
     * CAST(st.total_similarity AS numeric) AS recommendation_score
FROM Similar_Total st
LEFT JOIN Reactions_Events re ON st.user2 = re.utilisateur_id
LEFT JOIN Consulted_Publications_Events cpe ON st.user2 = cpe.utilisateur_id AND re.evenement_id = cpe.evenement_id
LEFT JOIN Interested_Events ie ON st.user2 = ie.utilisateur_id AND re.evenement_id = ie.evenement_id
JOIN Evenements e ON re.evenement_id = e.evenement_id
LEFT JOIN InteretsEvenements ie2 ON st.user1 = ie2.utilisateur_id AND e.evenement_id = ie2.evenement_id
WHERE st.total_similarity > 0 AND ie2.evenement_id IS NULL
    AND e.date_fin > CURRENT_DATE -- On ne recommande que les évenements qui ne sont pas encore passés
GROUP BY st.user1, e.evenement_id, e.nom, st.total_similarity, recommendation_score
ORDER BY st.user1, recommendation_score DESC;

-- Requête préparée pour obtenir les 5 évenements recommandées pour un utilisateur avec les plus grands scores (positifs uniquement)
PREPARE Recommended_Events_User(INT, INT) AS
SELECT * FROM Recommended_Events
WHERE utilisateur_id = $1 AND recommendation_score > 0
ORDER BY recommendation_score DESC
LIMIT $2;
