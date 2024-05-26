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


-- On crée une vue qui contient les utilisateurs qui sont intéressés par les mêmes événements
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


-- On crée une vue qui contient les utilisateurs qui ont consulté les publications d'un autre utilisateur
CREATE VIEW Similar_Consultations AS
SELECT c1.utilisateur_id AS user1, p.utilisateur_id AS user2, COUNT(*) AS common_consultations
FROM Consultations c1
JOIN Publications p ON c1.publication_id = p.publication_id
WHERE c1.utilisateur_id <> p.utilisateur_id
GROUP BY c1.utilisateur_id, p.utilisateur_id
HAVING COUNT(*) > 0;

PREPARE Similar_Consultations_User(INT) AS
SELECT * FROM Similar_Consultations
WHERE user1 = $1;


-- On crée une vue qui contient les utilisateurs triés par similarité totale décroissante
CREATE VIEW Similar_Total AS
SELECT user1, user2,
    COALESCE(sr.common_reactions, 0) + COALESCE(si.common_events, 0) + COALESCE(sc.common_consultations, 0) AS total_similarity
FROM (
    SELECT DISTINCT user1, user2 FROM Similar_Reactions
    UNION
    SELECT DISTINCT user1, user2 FROM Similar_Interests
    UNION
    SELECT DISTINCT user1, user2 FROM Similar_Consultations) users
LEFT JOIN Similar_Reactions sr ON users.user1 = sr.user1 AND users.user2 = sr.user2
LEFT JOIN Similar_Interests si ON users.user1 = si.user1 AND users.user2 = si.user2
LEFT JOIN Similar_Consultations sc ON users.user1 = sc.user1 AND users.user2 = sc.user2
ORDER BY total_similarity DESC;

PREPARE Similar_Total_User(INT) AS
SELECT * FROM Similar_Total
WHERE user1 = $1;


----- Recommandation Publication :
-- Vue récursive pour obtenir toutes les réponses d'une publication
CREATE RECURSIVE VIEW All_Responses AS (
    SELECT p1.publication_id, p1.publication_parent_id
    FROM Publications p1
    WHERE p1.publication_parent_id IS NOT NULL
    UNION ALL
    SELECT p2.publication_id, p2.publication_parent_id
    FROM Publications p2
    JOIN All_Responses ar ON p2.publication_parent_id = ar.publication_id
);

-- Vue pour obtenir les publications et toutes leurs réponses auxquelles l'utilisateur a consultées ou réagies
CREATE VIEW User_Interactions AS
SELECT c.utilisateur_id, p.publication_id
FROM Consultations c
JOIN Publications p ON c.publication_id = p.publication_id
UNION
SELECT r.utilisateur_id, p.publication_id
FROM Reactions r
JOIN Publications p ON r.publication_id = p.publication_id
UNION
SELECT ui.utilisateur_id, ar.publication_id
FROM User_Interactions ui
JOIN All_Responses ar ON ui.publication_id = ar.publication_parent_id;

-- On crée une vue qui contient les publications recommandés pour chaque utilisateur, dans l'ordre décroissant de score de recommandation
CREATE VIEW Recommended_Publications AS
SELECT st.user1 AS utilisateur_id, p.publication_id, p.titre, COUNT(*) AS recommendation_score
FROM Similar_Total st
JOIN Reactions r ON st.user2 = r.utilisateur_id
JOIN Publications p ON r.publication_id = p.publication_id
LEFT JOIN User_Interactions ui ON st.user1 = ui.utilisateur_id AND p.publication_id = ui.publication_id
WHERE st.total_similarity > 0
  AND ui.publication_id IS NULL
GROUP BY st.user1, p.publication_id, p.titre
ORDER BY st.user1, recommendation_score DESC;

PREPARE Recommended_Publications_User(INT) AS
SELECT * FROM Recommended_Publications
WHERE utilisateur_id = $1
ORDER BY recommendation_score DESC
LIMIT 10;


----- Recommandation Films :

-- Vue pour obtenir les films associés aux publications réagies positivement
CREATE VIEW Positive_Reactions_Films AS
SELECT r.utilisateur_id, pf.film_id, COUNT(*) AS reaction_count
FROM Reactions r
JOIN PublicationsFilms pf ON r.publication_id = pf.publication_id
WHERE r.type_id IN (SELECT type_id FROM TypesReactions WHERE nom IN ('like', 'love'))
GROUP BY r.utilisateur_id, pf.film_id;

-- Vue pour obtenir les films associés aux publications consultées
CREATE VIEW Consulted_Publications_Films AS
SELECT c.utilisateur_id, pf.film_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsFilms pf ON c.publication_id = pf.publication_id
GROUP BY c.utilisateur_id, pf.film_id;

-- Vue pour obtenir les films qui sont passés dans un évenement auquel l'utilisateur a participé
CREATE VIEW Event_Programs_Films AS
SELECT ie.utilisateur_id, pe.film_id, COUNT(*) AS program_count
FROM InteretsEvenements ie
JOIN ProgrammeEvenements pe ON ie.evenement_id = pe.evenement_id
GROUP BY ie.utilisateur_id, pe.film_id;

-- Vue pour obtenir les genres les plus intéressents en fonction des mots clés recherchés par l'utilisateur
CREATE VIEW Keyword_Genres AS
SELECT r.utilisateur_id, g.genre_id, COUNT(*) AS keyword_count
FROM Recherches r
JOIN MotsCles mc ON r.mot_cle_id = mc.mot_cle_id
JOIN GenresMotsCles gmc ON mc.mot_cle_id = gmc.mot_cle_id
JOIN Genres g ON gmc.genre_id = g.genre_id
GROUP BY r.utilisateur_id, g.genre_id;

-- Vue pour obtenir les films associés aux genres recherchés
CREATE VIEW Genre_Films AS
SELECT kg.utilisateur_id, f.film_id, COUNT(*) AS genre_count
FROM Keyword_Genres kg
JOIN Genres g ON kg.genre_id = g.genre_id
JOIN SousGenres sg ON sg.genre_id = g.genre_id
JOIN SousGenresProductions sgp ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Film f ON f.production_id = sgp.production_id
GROUP BY kg.utilisateur_id, f.film_id;

-- Vue pour calculer le score de recommandation pour les films grace aux vues précédentes
CREATE VIEW Recommended_Films AS
SELECT st.user1 AS utilisateur_id, f.film_id,
    (COALESCE(prf.reaction_count, 0) + COALESCE(cpf.consultation_count, 0) + 
    COALESCE(epf.program_count, 0) + COALESCE(gf.genre_count, 0)) * st.total_similarity AS recommendation_score
FROM Similar_Total st
LEFT JOIN Positive_Reactions_Films prf ON st.user2 = prf.utilisateur_id
LEFT JOIN Consulted_Publications_Films cpf ON st.user2 = cpf.utilisateur_id AND prf.film_id = cpf.film_id
LEFT JOIN Event_Programs_Films epf ON st.user2 = epf.utilisateur_id AND prf.film_id = epf.film_id
LEFT JOIN Genre_Films gf ON st.user2 = gf.utilisateur_id AND prf.film_id = gf.film_id
JOIN Film f ON prf.film_id = f.film_id
WHERE st.total_similarity > 0
GROUP BY st.user1, f.film_id, st.total_similarity
ORDER BY st.user1, recommendation_score DESC;

PREPARE Recommended_Films_User(INT) AS3
SELECT * FROM Recommended_Films
WHERE utilisateur_id = $1
ORDER BY recommendation_score DESC
LIMIT 10;



--- Recommandation Séries :

-- Vue pour obtenir les séries associés aux publications réagies positivement
CREATE VIEW Positive_Reactions_Series AS
SELECT r.utilisateur_id, ps.serie_id, COUNT(*) AS reaction_count
FROM Reactions r
JOIN PublicationsSeries ps ON r.publication_id = ps.publication_id
WHERE r.type_id IN (SELECT type_id FROM TypesReactions WHERE nom IN ('like', 'love'))
GROUP BY r.utilisateur_id, ps.serie_id;

-- Vue pour obtenir les séries associés aux publications consultées
CREATE VIEW Consulted_Publications_Series AS
SELECT c.utilisateur_id, ps.serie_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsSeries ps ON c.publication_id = ps.publication_id
GROUP BY c.utilisateur_id, ps.serie_id;


-- Vue pour obtenir les séries associés aux genres recherchés
CREATE VIEW Genre_Series AS
SELECT kg.utilisateur_id, s.serie_id, COUNT(*) AS genre_count
FROM Keyword_Genres kg
JOIN Genres g ON kg.genre_id = g.genre_id
JOIN SousGenres sg ON sg.genre_id = g.genre_id
JOIN SousGenresProductions sgp ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Series s ON s.production_id = sgp.production_id
GROUP BY kg.utilisateur_id, s.serie_id;

-- Vue pour calculer le score de recommandation pour les séries grace aux vues précédentes
CREATE VIEW Recommended_Series AS
SELECT st.user1 AS utilisateur_id, s.serie_id, 
    (COALESCE(prs.reaction_count, 0) + COALESCE(cps.consultation_count, 0) + 
    COALESCE(gs.genre_count, 0)) * st.total_similarity AS recommendation_score
FROM Similar_Total st
LEFT JOIN Positive_Reactions_Series prs ON st.user2 = prs.utilisateur_id
LEFT JOIN Consulted_Publications_Series cps ON st.user2 = cps.utilisateur_id AND prs.serie_id = cps.serie_id
LEFT JOIN Genre_Series gs ON st.user2 = gs.utilisateur_id AND prs.serie_id = gs.serie_id
JOIN Series s ON prs.serie_id = s.serie_id
WHERE st.total_similarity > 0
GROUP BY st.user1, s.serie_id, st.total_similarity
ORDER BY st.user1, recommendation_score DESC;

PREPARE Recommended_Series_User(INT) AS
SELECT * FROM Recommended_Series
WHERE utilisateur_id = $1
ORDER BY recommendation_score DESC
LIMIT 10;



-- Recommandation d'évenements : 

CREATE VIEW Positive_Reactions_Events AS
SELECT r.utilisateur_id, pe.evenement_id, COUNT(*) AS reaction_count
FROM Reactions r
JOIN PublicationsEvenements pe ON r.publication_id = pe.publication_id
WHERE r.type_id IN (SELECT type_id FROM TypesReactions WHERE nom IN ('like', 'love'))
GROUP BY r.utilisateur_id, pe.evenement_id;

CREATE VIEW Consulted_Publications_Events AS
SELECT c.utilisateur_id, pe.evenement_id, COUNT(*) AS consultation_count
FROM Consultations c
JOIN PublicationsEvenements pe ON c.publication_id = pe.publication_id
GROUP BY c.utilisateur_id, pe.evenement_id;

CREATE VIEW Interested_Events AS
SELECT ie.utilisateur_id, ie.evenement_id, COUNT(*) AS participation_count
FROM InteretsEvenements ie
GROUP BY ie.utilisateur_id, ie.evenement_id;

CREATE VIEW Recommended_Events AS
SELECT st.user1 AS utilisateur_id, e.evenement_id, e.nom,
    (COALESCE(pre.reaction_count, 0) + COALESCE(cpe.consultation_count, 0) + 
    COALESCE(ie.participation_count, 0)) * st.total_similarity AS recommendation_score
FROM Similar_Total st
LEFT JOIN Positive_Reactions_Events pre ON st.user2 = pre.utilisateur_id
LEFT JOIN Consulted_Publications_Events cpe ON st.user2 = cpe.utilisateur_id AND pre.evenement_id = cpe.evenement_id
LEFT JOIN Interested_Events ie ON st.user2 = ie.utilisateur_id AND pre.evenement_id = ie.evenement_id
JOIN Evenements e ON pre.evenement_id = e.evenement_id
WHERE st.total_similarity > 0
GROUP BY st.user1, e.evenement_id, e.nom, st.total_similarity
ORDER BY st.user1, recommendation_score DESC;

PREPARE Recommended_Events_User(INT) AS
SELECT * FROM Recommended_Events
WHERE utilisateur_id = $1
ORDER BY recommendation_score DESC, total_similarity DESC
LIMIT 10;
