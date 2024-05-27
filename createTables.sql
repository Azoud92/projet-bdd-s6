DROP DATABASE IF EXISTS cinenet;
CREATE DATABASE cinenet;

\c cinenet

DROP TABLE IF EXISTS Utilisateurs CASCADE;
DROP TABLE IF EXISTS PersonnesPhysiques CASCADE;
DROP TABLE IF EXISTS PersonnesMorales CASCADE;
DROP TABLE IF EXISTS RolesUtilisateurs CASCADE;
DROP TABLE IF EXISTS UtilisateurRoles CASCADE;
DROP TABLE IF EXISTS SuivisUtilisateurs CASCADE;
DROP TABLE IF EXISTS Productions CASCADE;
DROP TABLE IF EXISTS Films CASCADE;
DROP TABLE IF EXISTS Series CASCADE;
DROP TABLE IF EXISTS Realisateurs CASCADE;
DROP TABLE IF EXISTS ProductionsRealisateurs CASCADE;
DROP TABLE IF EXISTS Acteurs CASCADE;
DROP TABLE IF EXISTS ProductionsActeurs CASCADE;
DROP TABLE IF EXISTS Genres CASCADE;
DROP TABLE IF EXISTS SousGenres CASCADE;
DROP TABLE IF EXISTS SousGenresProductions CASCADE;
DROP TABLE IF EXISTS Lieux CASCADE;
DROP TABLE IF EXISTS Evenements CASCADE;
DROP TABLE IF EXISTS ArchivesEvenements CASCADE;
DROP TABLE IF EXISTS LiensWeb CASCADE;
DROP TABLE IF EXISTS ArchivesLiensWeb CASCADE;
DROP TABLE IF EXISTS ProgrammeEvenements CASCADE;
DROP TABLE IF EXISTS Publications CASCADE;
DROP TABLE IF EXISTS PublicationsSeries CASCADE;
DROP TABLE IF EXISTS PublicationsFilms CASCADE;
DROP TABLE IF EXISTS PublicationsEvenements CASCADE;
DROP TABLE IF EXISTS MotsCles CASCADE;
DROP TABLE IF EXISTS MotsClesPublications CASCADE;
DROP TABLE IF EXISTS MotsClesProductions CASCADE;
DROP TABLE IF EXISTS MotsClesGenres CASCADE;
DROP TABLE IF EXISTS MotsClesActeurs CASCADE;
DROP TABLE IF EXISTS OrganisateursEvenements CASCADE;
DROP TABLE IF EXISTS InteretsEvenements CASCADE;
DROP TABLE IF EXISTS TypesReactions CASCADE;
DROP TABLE IF EXISTS Reactions CASCADE;
DROP TABLE IF EXISTS Consultations CASCADE;
DROP TABLE IF EXISTS Recherches CASCADE;

/* Création des tables de la base de données CinéNet */

/* Table des utilisateurs */
/* Cette table contient les informations communes à tous les utilisateurs */
CREATE TABLE Utilisateurs (
    utilisateur_id SERIAL PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    mdp VARCHAR(255) NOT NULL
);

/* Table des personnes physiques */
/* Cette table contient les informations spécifiques aux personnes physiques */
CREATE TABLE PersonnesPhysiques (
    utilisateur_id INT PRIMARY KEY REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL
);

/* Table des personnes morales */
/* Cette table contient les informations spécifiques aux personnes morales (cinemas, maisons de production, etc.) */
CREATE TABLE PersonnesMorales (
    utilisateur_id INT PRIMARY KEY REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    nom_juridique VARCHAR(255) NOT NULL,
    type_utilisateur VARCHAR(50) NOT NULL
);

/* Table des rôles des utilisateurs */
/* Cette table contient les rôles que peuvent avoir les utilisateurs */
CREATE TABLE RolesUtilisateurs (
    role_id SERIAL PRIMARY KEY,
    nom VARCHAR(50) NOT NULL UNIQUE,
    descr TEXT NOT NULL UNIQUE
);

/* Table de liaison entre les utilisateurs et les rôles */
/* Cette table permet de donner des rôles à des utilisateurs */
CREATE TABLE UtilisateurRoles (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    role_id INT REFERENCES RolesUtilisateurs(role_id) ON DELETE CASCADE,
    PRIMARY KEY (utilisateur_id, role_id)
);

/* Table pour les liens d'amitié entre utilisateurs */
/* Cette table permet de gérer les liens d'amitié entre utilisateurs */
CREATE TABLE SuivisUtilisateurs (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    utilisateur_suivi_id INT REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    date_debut DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (utilisateur_id, utilisateur_suivi_id),
    CHECK (utilisateur_id != utilisateur_suivi_id) /* Pour éviter de se suivre soi-même */
);

/* Table des productions */
/* Cette table contient les informations communes aux films et séries */
CREATE TABLE Productions (
    production_id SERIAL PRIMARY KEY,
    titre VARCHAR(255) NOT NULL,
    date_sortie DATE NOT NULL
);

/* Table des films */
/* Cette table contient les informations spécifiques aux films */
CREATE TABLE Films (
    film_id INT PRIMARY KEY,
    duree INT NOT NULL,
    production_id INT NOT NULL REFERENCES Productions(production_id) ON DELETE CASCADE,
    CHECK (duree > 0)
);

/* Table des séries */
/* Cette table contient les informations spécifiques aux séries */
CREATE TABLE Series (
    serie_id INT PRIMARY KEY,
    nombre_saisons INT NOT NULL,
    nombre_episodes INT NOT NULL,
    production_id INT NOT NULL REFERENCES Productions(production_id) ON DELETE CASCADE
);

/* Table des réalisateurs */
/* Cette table contient les informations sur les réalisateurs */
CREATE TABLE Realisateurs (
    realisateur_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL
);

/* Table de liaison entre les productions et les réalisateurs */
CREATE TABLE ProductionsRealisateurs (
    production_id INT REFERENCES Productions(production_id) ON DELETE CASCADE,
    realisateur_id INT REFERENCES Realisateurs(realisateur_id) ON DELETE CASCADE,
    PRIMARY KEY (production_id, realisateur_id)
);

/* Table des acteurs */
/* Cette table contient les informations sur les acteurs */
CREATE TABLE Acteurs (
    acteur_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL
);

/* Table de liaison entre les productions et les acteurs */
CREATE TABLE ProductionsActeurs (
    production_id INT REFERENCES Productions(production_id) ON DELETE CASCADE,
    acteur_id INT REFERENCES Acteurs(acteur_id) ON DELETE CASCADE,
    PRIMARY KEY (production_id, acteur_id)
);

/* Table des genres */
/* Cette table contient les genres de films et séries */
CREATE TABLE Genres (
    genre_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL UNIQUE
);

/* Table des sous-genres */
/* Cette table contient les sous-genres de films et séries */
CREATE TABLE SousGenres (
    sous_genre_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL UNIQUE,
    genre_id INT NOT NULL REFERENCES Genres(genre_id) ON DELETE CASCADE
);

/* Table de liaison entre les sous-genres et les productions (films et séries) */
CREATE TABLE SousGenresProductions (
    sous_genre_id INT REFERENCES SousGenres(sous_genre_id) ON DELETE CASCADE,
    production_id INT REFERENCES Productions(production_id) ON DELETE CASCADE,
    PRIMARY KEY (sous_genre_id, production_id)
);

/* Table des lieux */
/* Cette table contient les informations sur les lieux des événements */
CREATE TABLE Lieux (
    lieu_id SERIAL PRIMARY KEY,
    adresse_ligne1 VARCHAR(255) NOT NULL,
    adresse_ligne2 VARCHAR(255),
    cp VARCHAR(10) NOT NULL, /* 10 pour les codes postaux étrangers */
    ville VARCHAR(255) NOT NULL,
    pays VARCHAR(255) NOT NULL
);

/* Table des événements */
/* Cette table contient les informations sur les événements */
CREATE TABLE Evenements (
    evenement_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    date_debut DATE NOT NULL,
    date_fin DATE NOT NULL,
    prix DECIMAL(10, 2) NOT NULL,
    nb_places INT NOT NULL,
    lieu_id INT NOT NULL REFERENCES Lieux(lieu_id) ON DELETE CASCADE
);

/* Table des archives des événements */
/* Cette table contient les informations sur les événements archivés */
CREATE TABLE ArchivesEvenements (
    evenement_id INT PRIMARY KEY REFERENCES Evenements(evenement_id) ON DELETE CASCADE,
    nb_participants INT NOT NULL
);

/* Table des liens web */
/* Cette table contient les liens web qui seront associés aux événements archivés */
CREATE TABLE LiensWeb (
    lien_id SERIAL PRIMARY KEY,
    lien VARCHAR(255) NOT NULL UNIQUE
);

/* Table de liaison entre les événements archivés et les liens web */
/* Cette table permet de lier les liens web aux événements archivés */
CREATE TABLE ArchivesLiensWeb (
    evenement_id INT REFERENCES ArchivesEvenements(evenement_id) ON DELETE CASCADE,
    lien_id INT REFERENCES LiensWeb(lien_id) ON DELETE CASCADE,
    PRIMARY KEY (evenement_id, lien_id)
);

/* Table des programmes des événements */
/* Cette table stocke les films qui seront programmés lors des événements */
CREATE TABLE ProgrammeEvenements (
    evenement_id INT REFERENCES Evenements(evenement_id) ON DELETE CASCADE,
    film_id INT REFERENCES Films(film_id) ON DELETE CASCADE,
    PRIMARY KEY (evenement_id, film_id)
);

/* Table des publications */
/* Cette table contient les informations sur les publications des utilisateurs */
CREATE TABLE Publications (
    publication_id SERIAL PRIMARY KEY,
    titre VARCHAR(255) NOT NULL,
    contenu TEXT NOT NULL,
    date_publication DATE NOT NULL DEFAULT CURRENT_DATE,
    auteur_id INT NOT NULL REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    reponse_id INT REFERENCES Publications(publication_id) ON DELETE CASCADE
);

/* Cette table contient les informations sur les publications qui concernent des séries */
CREATE TABLE PublicationsSeries (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    serie_id INT NOT NULL REFERENCES Series(serie_id) ON DELETE CASCADE
);

/* Cette table contient les informations sur les publications qui concernent des films */
CREATE TABLE PublicationsFilms (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    film_id INT NOT NULL REFERENCES Films(film_id) ON DELETE CASCADE
);

/* Cette table contient les informations sur les publications qui concernent des événements */
CREATE TABLE PublicationsEvenements (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    evenement_id INT NOT NULL REFERENCES Evenements(evenement_id) ON DELETE CASCADE
);

/* Table des mots-clés */
/* Cette table contient les mots-clés qui seront associés à divers éléments de la base de données */
CREATE TABLE MotsCles (
    mot_cle_id SERIAL PRIMARY KEY,
    mot_cle VARCHAR(255) NOT NULL
);

/* Table de liaison entre les mots-clés et les publications */
CREATE TABLE MotsClesPublications (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id) ON DELETE CASCADE,
    publication_id INT REFERENCES Publications(publication_id) ON DELETE CASCADE,
    PRIMARY KEY (mot_cle_id, publication_id)
);

/* Table de liaison entre les mots-clés et les productions */
CREATE TABLE MotsClesProductions (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id) ON DELETE CASCADE,
    production_id INT REFERENCES Productions(production_id) ON DELETE CASCADE,
    PRIMARY KEY (mot_cle_id, production_id)
);

/* Table de liaison entre les mots-clés et les genres */
CREATE TABLE MotsClesGenres (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id) ON DELETE CASCADE,
    genre_id INT REFERENCES Genres(genre_id) ON DELETE CASCADE,
    PRIMARY KEY (mot_cle_id, genre_id)
);

/* Table de liaison entre les mots-clés et les acteurs */
CREATE TABLE MotsClesActeurs (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id) ON DELETE CASCADE,
    acteur_id INT REFERENCES Acteurs(acteur_id) ON DELETE CASCADE,
    PRIMARY KEY (mot_cle_id, acteur_id)
);

/* Table de liaison entre les utilisateurs et les événements */
/* Cette table sert à savoir quels utilisateurs ont organisé quels événements */
CREATE TABLE OrganisateursEvenements (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    evenement_id INT REFERENCES Evenements(evenement_id) ON DELETE CASCADE,
    PRIMARY KEY (utilisateur_id, evenement_id)
);

/* Table de liaison entre les utilisateurs et les événements */
/* Cette table sert à savoir quels utilisateurs ont participé ou sont intéressés par quels événements */
CREATE TABLE InteretsEvenements (
    utilisateur_id INT REFERENCES PersonnesPhysiques(utilisateur_id) ON DELETE CASCADE,
    evenement_id INT REFERENCES Evenements(evenement_id) ON DELETE CASCADE,
    type_interet VARCHAR(50) CHECK (type_interet IN ('interesse', 'participe')),
    PRIMARY KEY (utilisateur_id, evenement_id)
);

/* Table des types de réactions */
/* Cette table contient les types de réactions que peuvent avoir les utilisateurs */
CREATE TABLE TypesReactions (
    type_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL UNIQUE
);

/* Table des réactions */
/* Cette table contient les réactions des utilisateurs aux publications */
CREATE TABLE Reactions (
    type_id INT REFERENCES TypesReactions(type_id) ON DELETE CASCADE,
    publication_id INT REFERENCES Publications(publication_id) ON DELETE CASCADE,
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    date_reaction DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (type_id, publication_id, utilisateur_id)
);

/* Table des consultations de publications */
/* Cette table contient les consultations des publications par les utilisateurs ainsi que la date */
CREATE TABLE Consultations (
    consultation_id SERIAL PRIMARY KEY,
    utilisateur_id INT NOT NULL REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    publication_id INT NOT NULL REFERENCES Publications(publication_id) ON DELETE CASCADE,
    date_consultation DATE NOT NULL DEFAULT CURRENT_DATE
);

/* Table des recherches */
/* Cette table contient les recherches de mots clés effectuées par les utilisateurs ainsi que la date */
CREATE TABLE Recherches (
    recherche_id SERIAL PRIMARY KEY,
    utilisateur_id INT NOT NULL REFERENCES Utilisateurs(utilisateur_id) ON DELETE CASCADE,
    mot_cle_id INT NOT NULL REFERENCES MotsCles(mot_cle_id) ON DELETE CASCADE,
    date_recherche DATE NOT NULL DEFAULT CURRENT_DATE
);

