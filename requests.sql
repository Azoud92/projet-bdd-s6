\! echo Quels sont les événements à venir, les films programmés ainsi que leurs réalisateurs ?
/* Une requête qui porte sur au moins trois tables : */
SELECT
    e.evenement_id,
    e.nom AS evenement_nom,
    e.date_debut,
    e.date_fin,
    p.titre AS film_titre,
    r.nom AS realisateur_nom,
    r.prenom AS realisateur_prenom
FROM Evenements e
JOIN ProgrammeEvenements pe ON e.evenement_id = pe.evenement_id
JOIN Films f ON pe.film_id = f.production_id
JOIN Productions p ON f.production_id = p.production_id
JOIN ProductionsRealisateurs pr ON p.production_id = pr.production_id
JOIN PersonnesPhysiques r ON pr.realisateur_id = r.utilisateur_id
WHERE e.date_debut > CURRENT_DATE
ORDER BY e.date_debut;

\! echo Quels sont les films les plus discutés dans les publications, avec le nombre de publications qui en parlent ?
/* Une requête qui porte sur au moins trois tables : */
SELECT p.titre AS Film, COUNT(pub.publication_id) AS NombreDePublications
FROM Films f
JOIN Productions p ON f.production_id = p.production_id
JOIN PublicationsFilms pf ON f.film_id = pf.film_id
JOIN Publications pub ON pf.publication_id = pub.publication_id
GROUP BY p.titre
ORDER BY NombreDePublications DESC;

\! echo Quels sont les utilisateurs étant amis i.e. se suivant mutuellement ?
/* Une auto jointure : */
SELECT u1.utilisateur_id AS utilisateur_1, u2.utilisateur_id AS utilisateur_2
FROM SuivisUtilisateurs u1
JOIN SuivisUtilisateurs u2 ON u1.utilisateur_id = u2.utilisateur_suivi_id AND u2.utilisateur_id = u1.utilisateur_suivi_id AND u1.utilisateur_id < u2.utilisateur_id
ORDER BY u1.utilisateur_id, u2.utilisateur_id;

\! echo Quels sont les événements auxquels ont participé des personnes physiques et un de leurs amis ? avec chaque paire d''amis listée une seule fois par événement
/* Une auto jointure : */
SELECT DISTINCT e.nom AS Evenement, pp1.nom AS Utilisateur, pp2.nom AS Ami
FROM Evenements e
JOIN InteretsEvenements ie1 ON e.evenement_id = ie1.evenement_id
JOIN InteretsEvenements ie2 ON e.evenement_id = ie2.evenement_id
JOIN SuivisUtilisateurs su1 ON ie1.utilisateur_id = su1.utilisateur_id AND ie2.utilisateur_id = su1.utilisateur_suivi_id
JOIN SuivisUtilisateurs su2 ON ie2.utilisateur_id = su2.utilisateur_id AND ie1.utilisateur_id = su2.utilisateur_suivi_id
JOIN PersonnesPhysiques pp1 ON ie1.utilisateur_id = pp1.utilisateur_id
JOIN PersonnesPhysiques pp2 ON su1.utilisateur_suivi_id = pp2.utilisateur_id
AND ie1.type_interet = 'participe'
AND ie2.type_interet = 'participe'
AND ie1.utilisateur_id != ie2.utilisateur_id
AND pp1.utilisateur_id < pp2.utilisateur_id;

\! echo Quels sont les utilisateurs ayant publié plus de publications que la moyenne ?
/* Une sous-requête corrélée : */
WITH MoyPublications AS ( /* Moy. des publi. par utilisateur */
    SELECT AVG(nb_publications) AS moy_publications
    FROM (
        SELECT COUNT(*) AS nb_publications
        FROM Publications
        GROUP BY auteur_id
    ) AS subquery
),

PersonnesPhysiquesPublications AS ( /* Pers. physiques et leurs publi. */
    SELECT 
        u.utilisateur_id,
        pp.nom || ' ' || pp.prenom AS nom_utilisateur,
        COUNT(p.publication_id) AS nombre_publications
    FROM Utilisateurs u
    JOIN PersonnesPhysiques pp ON u.utilisateur_id = pp.utilisateur_id
    LEFT JOIN Publications p ON u.utilisateur_id = p.auteur_id
    GROUP BY u.utilisateur_id, pp.nom, pp.prenom
),

PersonnesMoralesPublications AS ( /* Pers. morales et leurs publi. */
    SELECT 
        u.utilisateur_id,
        pm.nom_juridique AS nom_utilisateur,
        COUNT(p.publication_id) AS nombre_publications
    FROM Utilisateurs u
    JOIN PersonnesMorales pm ON u.utilisateur_id = pm.utilisateur_id
    LEFT JOIN Publications p ON u.utilisateur_id = p.auteur_id
    GROUP BY u.utilisateur_id, pm.nom_juridique
)

SELECT /* On regroupe les deux types d'utilisateurs */
    utilisateur_id,
    nom_utilisateur,
    nombre_publications
FROM PersonnesPhysiquesPublications
WHERE nombre_publications > (SELECT moy_publications FROM MoyPublications)

    UNION ALL

SELECT 
    utilisateur_id,
    nom_utilisateur,
    nombre_publications
FROM PersonnesMoralesPublications
WHERE nombre_publications > (SELECT moy_publications FROM MoyPublications);

\! echo Quels sont les utilisateurs qui n''ont jamais participé à un événement ?
/* Une sous-requête corrélée : */
SELECT u.utilisateur_id, u.email AS Utilisateur
FROM Utilisateurs u
WHERE NOT EXISTS (
    SELECT *
    FROM InteretsEvenements ie
    WHERE ie.utilisateur_id = u.utilisateur_id 
    AND ie.type_interet = 'participe'
);

\! echo Quelle est la date de la dernière publication de chaque utilisateur ?
/* Une sous-requête dans le FROM : */
SELECT user_info.email, user_info.lastPublicationDate
FROM (
    SELECT u.utilisateur_id, u.email, MAX(p.date_publication) AS lastPublicationDate
    FROM Utilisateurs u
    JOIN Publications p ON u.utilisateur_id = p.auteur_id
    GROUP BY u.utilisateur_id, u.email
) AS user_info;

\! echo Quels sont les événements pour lesquels un film de plus de 2 heures est au programme ?
/* Une sous-requête dans le WHERE : */
SELECT *
FROM Evenements e
WHERE EXISTS (
    SELECT *
    FROM ProgrammeEvenements pe
    JOIN Films f ON pe.film_id = f.production_id
    WHERE pe.evenement_id = e.evenement_id AND f.duree > 120
);

\! echo Quels utilisateurs n''ont jamais publié de publication ?
/* Une sous-requête dans le WHERE : */
SELECT u.email AS Utilisateur
FROM Utilisateurs u
WHERE u.utilisateur_id NOT IN (
    SELECT p.auteur_id
    FROM Publications p
);

\! echo Quels acteurs ont joué dans un grand nombre de productions i.e. plus de 5, avec des genres variés i.e. plus de 3 ?
/* Deux agrégats nécessitant GROUP BY et HAVING : */
SELECT a.nom AS Acteur, COUNT(DISTINCT p.production_id) AS NombreProductions, COUNT(DISTINCT g.genre_id) AS NombreGenres
FROM Acteurs a
JOIN ProductionsActeurs pa ON a.acteur_id = pa.acteur_id
JOIN Productions p ON pa.production_id = p.production_id
JOIN SousGenresProductions sgp ON p.production_id = sgp.production_id
JOIN SousGenres sg ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Genres g ON sg.genre_id = g.genre_id
GROUP BY a.nom
HAVING COUNT(DISTINCT p.production_id) > 5 AND COUNT(DISTINCT g.genre_id) > 3;

\! echo Quelle est la moyenne des durées maximales des films pour tous les réalisateurs, et combien en ont réalisé plus de 5 ?
/* Une requête impliquant le calcul de deux agrégats : */
WITH MaxDurations AS (
    SELECT 
        pr.realisateur_id,
        MAX(f.duree) AS max_duree
    FROM ProductionsRealisateurs pr
    JOIN Films f ON pr.production_id = f.production_id
    GROUP BY pr.realisateur_id
)
SELECT 
    AVG(max_duree) AS moyenne_durees_max,
    COUNT(realisateur_id) AS nb_rea_plus_5_films
FROM MaxDurations
WHERE realisateur_id IN (
    SELECT pr.realisateur_id
    FROM ProductionsRealisateurs pr
    GROUP BY pr.realisateur_id
    HAVING COUNT(pr.production_id) > 5
);

\! echo Quels sont les utilisateurs et leurs rôles détaillés en prenant en compte ceux qui n''ont pas de rôle ?
/* Une jointure externe : */
SELECT u.utilisateur_id, u.email, r.nom AS nom_role, r.descr AS description_role
FROM Utilisateurs u
LEFT JOIN UtilisateurRoles ur ON u.utilisateur_id = ur.utilisateur_id
LEFT JOIN RolesUtilisateurs r ON ur.role_id = r.role_id
ORDER BY u.utilisateur_id;

\! echo Quelles séries n''ont pas encore fait l''objet d''une publication ?
/* Une jointure externe : */
SELECT p.titre AS Serie
FROM Series s
LEFT JOIN PublicationsSeries ps ON s.serie_id = ps.serie_id
JOIN Productions p ON s.production_id = p.production_id
WHERE ps.serie_id IS NULL;

\! echo Quels sont les acteurs qui ont joué dans tous les genres de films ?
/* Deux requêtes équivalentes exprimant une condition de totalité,
l’une avec des sous requêtes corrélées et l’autre avec de l’agrégation : */
\! echo Requête 1 : avec des sous requêtes corrélées
SELECT a.nom 
FROM Acteurs a
WHERE NOT EXISTS (
    SELECT g.genre_id 
    FROM Genres g
    WHERE NOT EXISTS (
        SELECT 1 
        FROM Productions p
        JOIN SousGenresProductions sgp ON p.production_id = sgp.production_id
        JOIN ProductionsActeurs pa ON p.production_id = pa.production_id
        JOIN SousGenres sg ON sgp.sous_genre_id = sg.sous_genre_id
        WHERE pa.acteur_id = a.acteur_id AND sg.genre_id = g.genre_id
    )
);

\! echo Requête 2 : avec de l''agrégation
SELECT a.nom 
FROM Acteurs a
JOIN ProductionsActeurs pa ON a.acteur_id = pa.acteur_id
JOIN SousGenresProductions sgp ON pa.production_id = sgp.production_id
JOIN SousGenres sg ON sgp.sous_genre_id = sg.sous_genre_id
GROUP BY a.nom, a.acteur_id
HAVING COUNT(DISTINCT sg.genre_id) = (SELECT COUNT(*) FROM Genres);

\! echo Quelles sont les publications qui n''ont pas de réponse ?
/* Deux requêtes qui renverraient le même résultat si vos tables de contenaient pas de nulls, mais
qui renvoient des résultats différents ici : */
\! echo Requête 1 :
SELECT P1.publication_id, P1.titre, P1.contenu
FROM Publications P1
LEFT JOIN Publications P2 ON P1.publication_id = P2.reponse_id
WHERE P2.reponse_id IS NULL;

\! echo Requête 2 :
SELECT P1.publication_id, P1.titre, P1.contenu
FROM Publications P1
WHERE P1.publication_id NOT IN (
    SELECT P2.reponse_id
    FROM Publications P2
);

\! echo Requête 3 : Correction de la requête 2 pour qu''elle retourne le même résultat que la 1
SELECT P1.publication_id, P1.titre, P1.contenu
FROM Publications P1
WHERE NOT EXISTS (
    SELECT *
    FROM Publications P2
    WHERE P2.reponse_id = P1.publication_id
);

\! echo Quel est le prochain jour sans événement d''un lieu donné sur l''année ?
/* Une requête récursive : */
\prompt 'Veuillez entrer l''identifiant du lieu : ' lieu_id
WITH RECURSIVE DatesSansEvenement AS (
    SELECT CURRENT_DATE AS date_ajd
    UNION ALL
    SELECT (date_ajd + INTERVAL '1 day')::date
    FROM DatesSansEvenement
    WHERE date_ajd < CURRENT_DATE + INTERVAL '1 year'
),
EvenementsLieu AS (
    SELECT date_ajd AS date_evenement
    FROM DatesSansEvenement
    JOIN Evenements e ON date_ajd BETWEEN e.date_debut AND e.date_fin
    WHERE e.lieu_id = :lieu_id /* On fournit la variable lieu_id lors de l'exécution */
)
SELECT date_ajd
FROM DatesSansEvenement
WHERE date_ajd NOT IN (SELECT date_evenement FROM EvenementsLieu)
ORDER BY date_ajd
LIMIT 1;

\! echo Quels sont les amis d''amis de l''utilisateur d''id spécifié ?
/* Une requête récursive : */
\prompt 'Veuillez entrer l''identifiant de l''utilisateur : ' utilisateur_id
WITH RECURSIVE amis_recursifs AS (
    SELECT utilisateur_id, utilisateur_suivi_id AS ami_id, 1 AS niveau
    FROM SuivisUtilisateurs
    WHERE utilisateur_id = :utilisateur_id
    UNION ALL
    SELECT su.utilisateur_id, su.utilisateur_suivi_id AS ami_id, ar.niveau + 1
    FROM SuivisUtilisateurs su
    JOIN amis_recursifs ar ON su.utilisateur_id = ar.ami_id
    WHERE ar.niveau < 2  /* On s'arrête au niveau 2 (amis d'amis) sinon on a une récursion infinie */
)
SELECT DISTINCT ami_id 
FROM amis_recursifs
WHERE ami_id != :utilisateur_id AND niveau = 2;

\! echo Quels sont les 5 productions dont les gens ont le plus discuté chaque année ?
/* Une requête utilisant le fenêtrage : */
WITH ProductionRanks AS (
    SELECT 
        p.titre AS Production, 
        EXTRACT(YEAR FROM pub.date_publication) AS Annee,
        COUNT(pub.publication_id) AS NombreDePublications,
        ROW_NUMBER() OVER (PARTITION BY EXTRACT(YEAR FROM pub.date_publication) ORDER BY COUNT(pub.publication_id) DESC) AS Classement
    FROM Productions p
    LEFT JOIN PublicationsFilms pf ON p.production_id = pf.film_id
    LEFT JOIN PublicationsSeries ps ON p.production_id = ps.serie_id
    LEFT JOIN Publications pub ON pub.publication_id = pf.publication_id OR pub.publication_id = ps.publication_id
    WHERE pub.date_publication IS NOT NULL
    GROUP BY p.titre, EXTRACT(YEAR FROM pub.date_publication)
)
SELECT Production, Annee, NombreDePublications, Classement
FROM ProductionRanks
WHERE Classement <= 5
ORDER BY Annee, Classement;

\! echo Quels sont les 10 utilisateurs les plus actifs en termes de publications et de réactions ?
SELECT u.utilisateur_id, u.email, COUNT(DISTINCT p.publication_id) AS nombre_publications, COUNT(DISTINCT r.type_id) AS nombre_reactions
FROM Utilisateurs u
LEFT JOIN Publications p ON u.utilisateur_id = p.auteur_id
LEFT JOIN Reactions r ON u.utilisateur_id = r.utilisateur_id
GROUP BY u.utilisateur_id, u.email
ORDER BY (COUNT(DISTINCT p.publication_id) + COUNT(DISTINCT r.type_id)) DESC, COUNT(DISTINCT p.publication_id) DESC, COUNT(DISTINCT r.type_id) DESC
LIMIT 10;

\! echo Quels sont les films qui ont été projetés lors d''événements ayant eu un nombre de participants supérieur à la moyenne ?
WITH MoyenneParticipants AS (
    SELECT AVG(ae.nb_participants) AS moyenne
    FROM ArchivesEvenements ae
),
EvenementsPopulaires AS (
    SELECT e.evenement_id
    FROM Evenements e
    JOIN ArchivesEvenements ae ON e.evenement_id = ae.evenement_id
    WHERE ae.nb_participants > (SELECT moyenne FROM MoyenneParticipants)
)
SELECT p.titre
FROM Productions p
JOIN Films f ON p.production_id = f.production_id
JOIN ProgrammeEvenements pe ON f.production_id = pe.film_id
JOIN EvenementsPopulaires ep ON pe.evenement_id = ep.evenement_id;