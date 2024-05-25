/* Requête qui porte sur au moins trois tables : */
/* Quels sont les films les plus discutés dans les publications,
    avec le nombre de publications qui en parlent ? */

SELECT f.titre AS Film, COUNT(p.publication_id) AS NombreDePublications
FROM Films f, Publications p, PublicationsFilms pf
WHERE f.film_id = pf.film_id
AND pf.publication_id = p.publication_id
GROUP BY f.titre
ORDER BY NombreDePublications DESC;


/* Requête avec une 'auto jointure' (jointure de deux copies d’une même table) : */
/* Quels sont les événements passés auxquels ont participé des personnes physiques et un de leurs amis ?
    (avec chaque paire d'amis listée une seule fois par événement) */

SELECT DISTINCT e.titre AS Evenement, pp1.nom AS Utilisateur, pp2.nom AS Ami
FROM Evenements e
JOIN InteretsEvenements ie1 ON e.evenement_id = ie1.evenement_id
JOIN InteretsEvenements ie2 ON e.evenement_id = ie2.evenement_id
JOIN SuivisUtilisateurs su ON ie1.utilisateur_id = su.utilisateur_id
JOIN PersonnesPhysiques pp1 ON ie1.utilisateur_id = pp1.utilisateur_id
JOIN PersonnesPhysiques pp2 ON su.ami_id = pp2.utilisateur_id
WHERE e.date_fin < CURRENT_DATE
AND ie1.type_interet = 'participe'
AND ie2.type_interet = 'participe'
AND ie1.utilisateur_id != ie2.utilisateur_id
AND ie2.utilisateur_id = su.ami_id
AND pp1.utilisateur_id < pp2.utilisateur_id;


/* Requête avec une sous-requête corrélée : */
/* Quels sont les utilisateurs qui n'ont jamais participé à un événement ? */

SELECT u.nom AS Utilisateur
FROM Utilisateurs u
WHERE NOT EXISTS (
    SELECT *
    FROM InteretsEvenements ie
    WHERE ie.utilisateur_id = u.utilisateur_id 
    AND ie.type_interet = 'participe'
);


/* Requête avec une sous-requête dans le FROM : */
/* Quelle est la date de la dernière publication de chaque utilisateur ? */

SELECT user_info.email, user_info.lastPublicationDate
FROM (
    SELECT u.utilisateur_id, u.email, MAX(p.date_publication) AS lastPublicationDate
    FROM Utilisateurs u
    JOIN Publications p ON u.utilisateur_id = p.utilisateur_id
    GROUP BY u.utilisateur_id, u.email
) AS user_info;


/* Requête avec une sous-requête dans le WHERE : */
/* Quels utilisateurs n'ont jamais publié de publication ? */

SELECT u.email AS Utilisateur
FROM Utilisateurs u
WHERE u.utilisateur_id NOT IN (
    SELECT p.utilisateur_id
    FROM Publications p
    WHERE p.date_publication > CURRENT_DATE - INTERVAL '1 year'
);


/* Requête avec deux agrégats nécessitant GROUP BY et HAVING : */
/* Quels acteurs ont joué dans un grand nombre de productions (plus de 5) avec des genres variés (plus de 3) ? */

SELECT a.nom AS Acteur, COUNT(DISTINCT p.production_id) AS NombreProductions, COUNT(DISTINCT g.genre_id) AS NombreGenres
FROM Acteurs a
JOIN ProductionsActeurs pa ON a.acteur_id = pa.acteur_id
JOIN Productions p ON pa.production_id = p.production_id
JOIN SousGenresProductions sgp ON p.production_id = sgp.production_id
JOIN SousGenres sg ON sgp.sous_genre_id = sg.sous_genre_id
JOIN Genres g ON sg.genre_id = g.genre_id
GROUP BY a.nom
HAVING COUNT(DISTINCT p.production_id) > 5 AND COUNT(DISTINCT g.genre_id) > 3;


/* Requête impliquant le calcul de deux agrégats */
/* TODO : JSP */


/* Requête avec une jointure externe */
/* Quels séries n'ont pas encore été le sujet d'une publication ? */

SELECT s.titre AS Serie
FROM Series s
LEFT JOIN PublicationsSeries ps ON s.serie_id = ps.serie_id
WHERE ps.serie_id IS NULL;


/* Deux requêtes équivalentes exprimant une condition de totalité,
    l’une avec des sous requêtes corrélées et l’autre avec de l’agrégation : */
/* Quels sont les acteurs qui ont joué dans tous les genres de films ? */

SELECT a.nom FROM Acteurs a
WHERE NOT EXISTS (
    SELECT g.genre_id FROM Genres g
    WHERE NOT EXISTS (
        SELECT 1 FROM Films f
        JOIN FilmsGenres fg ON f.film_id = fg.film_id
        JOIN FilmsActeurs fa ON f.film_id = fa.film_id
        WHERE fa.acteur_id = a.acteur_id AND fg.genre_id = g.genre_id
    )
);

--- OU ---

SELECT a.nom FROM Acteurs a
JOIN FilmsActeurs fa ON a.acteur_id = fa.acteur_id
JOIN FilmsGenres fg ON fa.film_id = fg.film_id
GROUP BY a.nom
HAVING COUNT(DISTINCT fg.genre_id) = (SELECT COUNT(*) FROM Genres);


/* deux requêtes qui renverraient le même résultat si vos tables de contenaient pas de nulls, mais
qui renvoient des résultats différents ici : */
/* TODO : Pas capté */


/* Requête récursive : */
/* Quels sont les amis d'amis de l'utilisateur d'id 1 ? */

WITH RECURSIVE amis_recursifs AS (
    SELECT utilisateur_id, ami_id FROM SuivisUtilisateurs
    WHERE utilisateur_id = 1
    UNION ALL
    SELECT su.utilisateur_id, su.ami_id
    FROM SuivisUtilisateurs su
    JOIN amis_recursifs ON su.utilisateur_id = amis_recursifs.ami_id
)
SELECT * FROM amis_recursifs;

/* Requête utilisant le fenêtrage : */
/* Quels sont les 5 productions dont les gens ont le plus discutés chaque année ? */

WITH ProductionRanks AS (
    SELECT p.titre AS Production, EXTRACT(YEAR FROM pub.date_publication) AS Annee,
        COUNT(pub.publication_id) AS NombreDePublications,
        RANK() OVER (PARTITION BY EXTRACT(YEAR FROM pub.date_publication) ORDER BY COUNT(pub.publication_id) DESC) AS Classement
    FROM Productions p
    LEFT JOIN PublicationsFilms pf ON p.production_id = pf.production_id
    LEFT JOIN PublicationsSeries ps ON p.production_id = ps.production_id
    LEFT JOIN Publications pub ON pub.publication_id = pf.publication_id OR pub.publication_id = ps.publication_id
    GROUP BY p.titre, EXTRACT(YEAR FROM pub.date_publication)
)
SELECT Production, Annee, NombreDePublications, Classement
FROM ProductionRanks
WHERE Classement <= 5
ORDER BY Annee, Classement;


/* TODO : NE PAS OUBLIER DE TESTER LES REQUÊTES */

