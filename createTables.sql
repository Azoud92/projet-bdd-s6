/* Création des tables de la base de données CinéNet */


/* Table des types d'utilisateurs */
CREATE TABLE TypesUtilisateurs (
    type_id SERIAL PRIMARY KEY,
    description TEXT NOT NULL
);

/* Table des utilisateurs */
CREATE TABLE Utilisateurs (
    utilisateur_id SERIAL PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    mdp VARCHAR(255) NOT NULL,
    type_id INT REFERENCES TypesUtilisateurs(type_id),
    CHECK (utilisateur_id IN (SELECT utilisateur_id FROM PersonnesPhysiques) OR
        utilisateur_id IN (SELECT utilisateur_id FROM PersonnesMorales))
);

/* Table des personnes physiques */
CREATE TABLE PersonnesPhysiques (
    utilisateur_id INT PRIMARY KEY REFERENCES Utilisateurs(utilisateur_id),
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL,
    CHECK (utilisateur_id NOT IN (SELECT utilisateur_id FROM PersonnesMorales))
);

/* Table des personnes morales */
CREATE TABLE PersonnesMorales (
    utilisateur_id INT PRIMARY KEY REFERENCES Utilisateurs(utilisateur_id),
    nom_juridique VARCHAR(255) NOT NULL,
    CHECK (utilisateur_id NOT IN (SELECT utilisateur_id FROM PersonnesPhysiques))
);

/* Table des rôles des utilisateurs */
CREATE TABLE RolesUtilisateurs (
    role_id SERIAL PRIMARY KEY,
    description TEXT NOT NULL
    /*TODO: Ajouter peut etre un nom de role*/
);

/* Table de liaison entre les utilisateurs et les rôles */
CREATE TABLE UtilisateurRoles (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id),
    role_id INT REFERENCES RolesUtilisateurs(role_id),
    PRIMARY KEY (utilisateur_id, role_id)
);

/* Table pour les liens d'amitié entre utilisateurs */
CREATE TABLE SuivisUtilisateurs (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id),
    utilisateur_suivi_id INT REFERENCES Utilisateurs(utilisateur_id),
    date_debut DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (utilisateur_id, utilisateur_suivi_id),
    CHECK (utilisateur_id != utilisateur_suivi_id) /* Pour éviter de se suivre soi-même */
);


CREATE TABLE Productions (
    production_id SERIAL PRIMARY KEY,
    titre VARCHAR(255) NOT NULL,
    date_sortie DATE NOT NULL
);

CREATE TABLE Films (
    film_id INT PRIMARY KEY,
    duree INT NOT NULL,
    production_id INT REFERENCES Productions(production_id),
    CHECK (production_id NOT IN (SELECT production_id FROM Series))
);

CREATE TABLE Series (
    serie_id INT PRIMARY KEY,
    nombre_saisons INT NOT NULL,
    nombre_episodes INT NOT NULL,
    production_id INT REFERENCES Productions(production_id),
    CHECK (production_id NOT IN (SELECT production_id FROM Films))
);

/* Table de liaison entre les productions et les réalisateurs */
CREATE TABLE ProductionsRealisateurs (
    production_id INT REFERENCES Productions(production_id),
    realisateur_id INT REFERENCES Realisateurs(realisateur_id),
    PRIMARY KEY (production_id, realisateur_id)
);

/* Table de liaison entre les productions et les acteurs */
CREATE TABLE ProductionsActeurs (
    production_id INT REFERENCES Productions(production_id),
    acteur_id INT REFERENCES Acteurs(acteur_id),
    PRIMARY KEY (production_id, acteur_id)
);

CREATE TABLE Genres (
    genre_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL
);

CREATE TABLE SousGenres (
    sous_genre_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    genre_id INT REFERENCES Genres(genre_id)
);

CREATE TABLE SousGenresProductions (
    sous_genre_id INT REFERENCES SousGenres(sous_genre_id),
    production_id INT REFERENCES Productions(production_id),
    PRIMARY KEY (sous_genre_id, production_id)
);

CREATE TABLE Realisateurs (
    realisateur_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL
);

CREATE TABLE Acteurs (
    acteur_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    date_naissance DATE NOT NULL
);

CREATE TABLE Lieux (
    lieu_id SERIAL PRIMARY KEY,
    adresse_ligne1 VARCHAR(255) NOT NULL,
    adresse_ligne2 VARCHAR(255),
    cp VARCHAR(10) NOT NULL, /* 10 pour les codes postaux étrangers */
    ville VARCHAR(255) NOT NULL,
    pays VARCHAR(255) NOT NULL
);

CREATE TABLE Evenements (
    evenement_id SERIAL PRIMARY KEY,
    nom VARCHAR(255) NOT NULL,
    date_debut DATE NOT NULL,
    date_fin DATE NOT NULL,
    prix DECIMAL(10, 2) NOT NULL,
    nb_places INT NOT NULL,
    lieu_id INT REFERENCES Lieux(lieu_id)
);

CREATE TABLE ArchivesEvenements (
    evenement_id INT PRIMARY KEY REFERENCES Evenements(evenement_id),
    nb_participants INT NOT NULL,
    UNIQUE (evenement_id) /* Pour qu'un événement ne soit archivé qu'une seule fois */
);

CREATE TABLE LiensWeb (
    lien_id SERIAL PRIMARY KEY,
    lien VARCHAR(255) NOT NULL
);

CREATE TABLE ArchivesLiensWeb (
    evenement_id INT REFERENCES ArchivesEvenements(evenement_id),
    lien_id INT REFERENCES LiensWeb(lien_id),
    PRIMARY KEY (evenement_id, lien_id)
);

CREATE TABLE ProgrammeEvenements (
    evenement_id INT REFERENCES Evenements(evenement_id),
    film_id INT REFERENCES Films(film_id),
    PRIMARY KEY (evenement_id, film_id)
);

CREATE TABLE Publications (
    publication_id SERIAL PRIMARY KEY,
    titre VARCHAR(255) NOT NULL,
    contenu TEXT NOT NULL,
    date_publication DATE NOT NULL DEFAULT CURRENT_DATE,
    auteur_id INT REFERENCES Utilisateurs(utilisateur_id),
    reponse_id INT REFERENCES Publications(publication_id)
);

CREATE TABLE PublicationsSeries (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    serie_id INT REFERENCES Series(serie_id),
    CHECK (publication_id NOT IN (SELECT publication_id FROM PublicationsFilms) AND
        publication_id NOT IN (SELECT publication_id FROM PublicationsEvenements))
);

CREATE TABLE PublicationsFilms (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    film_id INT REFERENCES Films(film_id),
    CHECK (publication_id NOT IN (SELECT publication_id FROM PublicationsSeries) AND
        publication_id NOT IN (SELECT publication_id FROM PublicationsEvenements))
);

CREATE TABLE PublicationsEvenements (
    publication_id INT PRIMARY KEY REFERENCES Publications(publication_id),
    evenement_id INT REFERENCES Evenements(evenement_id),
    CHECK (publication_id NOT IN (SELECT publication_id FROM PublicationsFilms) AND
        publication_id NOT IN (SELECT publication_id FROM PublicationsSeries))
);

CREATE TABLE MotsCles (
    mot_cle_id SERIAL PRIMARY KEY,
    mot_cle VARCHAR(255) NOT NULL
);

CREATE TABLE MotsClesPublications (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id),
    publication_id INT REFERENCES Publications(publication_id),
    PRIMARY KEY (mot_cle_id, publication_id)
);

CREATE TABLE MotsClesProductions (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id),
    production_id INT REFERENCES Productions(production_id),
    PRIMARY KEY (mot_cle_id, production_id)
);

CREATE TABLE MotsClesGenres (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id),
    genre_id INT REFERENCES Genres(genre_id),
    PRIMARY KEY (mot_cle_id, genre_id)
);

CREATE TABLE MotsClesActeurs (
    mot_cle_id INT REFERENCES MotsCles(mot_cle_id),
    acteur_id INT REFERENCES Acteurs(acteur_id),
    PRIMARY KEY (mot_cle_id, acteur_id)
);

/* Table de liaison entre les utilisateurs et les événements */
CREATE TABLE OrganisateursEvenements (
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id),
    evenement_id INT REFERENCES Evenements(evenement_id),
    PRIMARY KEY (utilisateur_id, evenement_id)
);

CREATE TABLE InteretsEvenements (
    utilisateur_id INT REFERENCES PersonnesPhysiques(utilisateur_id),
    evenement_id INT REFERENCES Evenements(evenement_id),
    type_interet VARCHAR(50) CHECK (type_interet IN ('interesse', 'participe')),
    PRIMARY KEY (utilisateur_id, evenement_id)
);

CREATE TABLE TypesReactions (
    type_id SERIAL PRIMARY KEY,
    description VARCHAR(255) NOT NULL
);

CREATE TABLE Reactions (
    type_id INT REFERENCES TypesReactions(type_id),
    publication_id INT REFERENCES Publications(publication_id),
    utilisateur_id INT REFERENCES Utilisateurs(utilisateur_id),
    date_reaction DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (type_id, publication_id, utilisateur_id)
);
