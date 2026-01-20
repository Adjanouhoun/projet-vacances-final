-- =============================================================================
-- PROJET ITINÉRAIRE DE VACANCES - Script d'initialisation PostgreSQL
-- =============================================================================
-- Ce script crée toutes les tables du diagramme de classes
-- Exécuté automatiquement au démarrage du conteneur PostgreSQL
-- Auteur : Amadou Adjanouhoun
-- Date : Janvier 2026
-- =============================================================================

-- Activer l'extension PostGIS
CREATE EXTENSION IF NOT EXISTS postgis;

-- Activer l'extension pour les UUID (optionnel)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =============================================================================
-- TABLE REGION
-- =============================================================================
CREATE TABLE IF NOT EXISTS region (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    code VARCHAR(10) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE region IS 'Régions de France (ex: Île-de-France)';

-- =============================================================================
-- TABLE DEPARTEMENT
-- =============================================================================
CREATE TABLE IF NOT EXISTS departement (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    code VARCHAR(5) NOT NULL UNIQUE,
    region_id INTEGER REFERENCES region(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE departement IS 'Départements (ex: Paris 75, Seine-et-Marne 77)';

-- =============================================================================
-- TABLE COMMUNE
-- =============================================================================
CREATE TABLE IF NOT EXISTS commune (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    code_insee VARCHAR(10) NOT NULL UNIQUE,
    departement_id INTEGER REFERENCES departement(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE commune IS 'Communes d''Île-de-France';

-- =============================================================================
-- TABLE MAIN_CATEGORIE
-- =============================================================================
CREATE TABLE IF NOT EXISTS main_categorie (
    id SERIAL PRIMARY KEY,
    libelle VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    poids FLOAT DEFAULT 1.0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE main_categorie IS 'Catégories principales des POI (10 catégories)';

-- =============================================================================
-- TABLE SUB_CATEGORIE
-- =============================================================================
CREATE TABLE IF NOT EXISTS sub_categorie (
    id SERIAL PRIMARY KEY,
    libelle VARCHAR(100) NOT NULL,
    description TEXT,
    temps_visite INTEGER DEFAULT 60,  -- en minutes
    main_category_id INTEGER NOT NULL REFERENCES main_categorie(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(libelle, main_category_id)
);

COMMENT ON TABLE sub_categorie IS 'Sous-catégories avec temps de visite estimé';
COMMENT ON COLUMN sub_categorie.temps_visite IS 'Temps de visite estimé en minutes';

-- =============================================================================
-- TABLE ADRESSE
-- =============================================================================
CREATE TABLE IF NOT EXISTS adresse (
    id SERIAL PRIMARY KEY,
    adresse_complete VARCHAR(500),
    code_postal VARCHAR(10),
    ville VARCHAR(100),
    commune_id INTEGER REFERENCES commune(id) ON DELETE SET NULL,
    departement_id INTEGER REFERENCES departement(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE adresse IS 'Adresses des POI';

-- =============================================================================
-- TABLE POI (Table centrale)
-- =============================================================================
CREATE TABLE IF NOT EXISTS poi (
    id SERIAL PRIMARY KEY,
    external_id VARCHAR(255) UNIQUE,  -- ID DataTourisme
    libelle VARCHAR(500) NOT NULL,
    description TEXT,
    longitude FLOAT NOT NULL,
    latitude FLOAT NOT NULL,
    geom GEOMETRY(Point, 4326),       -- Colonne PostGIS
    h3_index VARCHAR(20),             -- Index H3 Uber
    density_h3_r8 FLOAT DEFAULT 0,
    diversity_h3_r8 FLOAT DEFAULT 0,
    popularity FLOAT DEFAULT 0,
    final_score FLOAT DEFAULT 0,
    main_category_id INTEGER REFERENCES main_categorie(id) ON DELETE SET NULL,
    sub_category_id INTEGER REFERENCES sub_categorie(id) ON DELETE SET NULL,
    adresse_id INTEGER REFERENCES adresse(id) ON DELETE SET NULL,
    source VARCHAR(50) DEFAULT 'datatourisme',
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE poi IS 'Points d''Intérêt touristiques (table centrale)';
COMMENT ON COLUMN poi.external_id IS 'Identifiant externe DataTourisme (@id)';
COMMENT ON COLUMN poi.geom IS 'Colonne géométrique PostGIS pour requêtes spatiales';
COMMENT ON COLUMN poi.h3_index IS 'Index H3 Uber pour filtrage géospatial rapide';
COMMENT ON COLUMN poi.final_score IS 'Score final calculé (0-1)';

-- Index spatial sur la colonne geom
CREATE INDEX IF NOT EXISTS idx_poi_geom ON poi USING GIST(geom);

-- Index sur les colonnes fréquemment utilisées
CREATE INDEX IF NOT EXISTS idx_poi_h3_index ON poi(h3_index);
CREATE INDEX IF NOT EXISTS idx_poi_main_category ON poi(main_category_id);
CREATE INDEX IF NOT EXISTS idx_poi_sub_category ON poi(sub_category_id);
CREATE INDEX IF NOT EXISTS idx_poi_final_score ON poi(final_score DESC);
CREATE INDEX IF NOT EXISTS idx_poi_is_active ON poi(is_active);

-- =============================================================================
-- TABLE UTILISATEUR
-- =============================================================================
CREATE TABLE IF NOT EXISTS utilisateur (
    id SERIAL PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    nom VARCHAR(100),
    prenom VARCHAR(100),
    mot_de_passe VARCHAR(255) NOT NULL,
    date_creation TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE utilisateur IS 'Utilisateurs de l''application';

-- =============================================================================
-- TABLE ITINERAIRE
-- =============================================================================
CREATE TABLE IF NOT EXISTS itineraire (
    id SERIAL PRIMARY KEY,
    libelle VARCHAR(255) NOT NULL,
    description TEXT,
    date_creation TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    date_debut DATE,
    date_fin DATE,
    id_utilisateur INTEGER NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    is_public BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE itineraire IS 'Itinéraires de vacances créés par les utilisateurs';

-- Index
CREATE INDEX IF NOT EXISTS idx_itineraire_utilisateur ON itineraire(id_utilisateur);

-- =============================================================================
-- TABLE ITINERAIRE_POI (Table de liaison)
-- =============================================================================
CREATE TABLE IF NOT EXISTS itineraire_poi (
    id SERIAL PRIMARY KEY,
    itineraire_id INTEGER NOT NULL REFERENCES itineraire(id) ON DELETE CASCADE,
    poi_id INTEGER NOT NULL REFERENCES poi(id) ON DELETE CASCADE,
    ordre INTEGER NOT NULL DEFAULT 0,
    temps_prevu TIME,
    jour INTEGER DEFAULT 1,  -- Jour dans l'itinéraire (1, 2, 3...)
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(itineraire_id, poi_id, jour)
);

COMMENT ON TABLE itineraire_poi IS 'Table de liaison entre Itineraire et POI';
COMMENT ON COLUMN itineraire_poi.ordre IS 'Position du POI dans l''itinéraire du jour';
COMMENT ON COLUMN itineraire_poi.temps_prevu IS 'Heure prévue de visite';
COMMENT ON COLUMN itineraire_poi.jour IS 'Numéro du jour dans l''itinéraire';

-- Index
CREATE INDEX IF NOT EXISTS idx_itineraire_poi_itineraire ON itineraire_poi(itineraire_id);
CREATE INDEX IF NOT EXISTS idx_itineraire_poi_poi ON itineraire_poi(poi_id);

-- =============================================================================
-- TABLE AVIS (TripAdvisor et autres sources)
-- =============================================================================
CREATE TABLE IF NOT EXISTS avis (
    id SERIAL PRIMARY KEY,
    poi_id INTEGER NOT NULL REFERENCES poi(id) ON DELETE CASCADE,
    source VARCHAR(50) NOT NULL DEFAULT 'tripadvisor',
    external_id VARCHAR(255),  -- ID de l'avis dans la source
    rating FLOAT CHECK (rating >= 0 AND rating <= 5),
    commentaire TEXT,
    date_avis DATE,
    auteur VARCHAR(200),
    langue VARCHAR(10) DEFAULT 'fr',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(poi_id, source, external_id)
);

COMMENT ON TABLE avis IS 'Avis et ratings des POI (TripAdvisor, Google, etc.)';
COMMENT ON COLUMN avis.source IS 'Source de l''avis (tripadvisor, google, etc.)';
COMMENT ON COLUMN avis.rating IS 'Note sur 5';

-- Index
CREATE INDEX IF NOT EXISTS idx_avis_poi ON avis(poi_id);
CREATE INDEX IF NOT EXISTS idx_avis_source ON avis(source);
CREATE INDEX IF NOT EXISTS idx_avis_rating ON avis(rating DESC);

-- =============================================================================
-- TABLE PIPELINE_LOG (Suivi des exécutions)
-- =============================================================================
CREATE TABLE IF NOT EXISTS pipeline_log (
    id SERIAL PRIMARY KEY,
    pipeline_name VARCHAR(100) NOT NULL,
    execution_date TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL,  -- SUCCESS, FAILED, RUNNING
    records_extracted INTEGER DEFAULT 0,
    records_transformed INTEGER DEFAULT 0,
    records_loaded INTEGER DEFAULT 0,
    records_updated INTEGER DEFAULT 0,
    records_errors INTEGER DEFAULT 0,
    duration_seconds FLOAT,
    error_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE pipeline_log IS 'Logs d''exécution des pipelines ETL';

-- Index
CREATE INDEX IF NOT EXISTS idx_pipeline_log_name ON pipeline_log(pipeline_name);
CREATE INDEX IF NOT EXISTS idx_pipeline_log_date ON pipeline_log(execution_date DESC);

-- =============================================================================
-- TRIGGER POUR MISE À JOUR AUTOMATIQUE DE updated_at
-- =============================================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Appliquer le trigger sur toutes les tables
CREATE TRIGGER update_region_updated_at BEFORE UPDATE ON region FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_departement_updated_at BEFORE UPDATE ON departement FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_commune_updated_at BEFORE UPDATE ON commune FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_main_categorie_updated_at BEFORE UPDATE ON main_categorie FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_sub_categorie_updated_at BEFORE UPDATE ON sub_categorie FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_adresse_updated_at BEFORE UPDATE ON adresse FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_poi_updated_at BEFORE UPDATE ON poi FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_utilisateur_updated_at BEFORE UPDATE ON utilisateur FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_itineraire_updated_at BEFORE UPDATE ON itineraire FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_avis_updated_at BEFORE UPDATE ON avis FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- TRIGGER POUR MISE À JOUR AUTOMATIQUE DE LA COLONNE GEOM
-- =============================================================================
CREATE OR REPLACE FUNCTION update_poi_geom()
RETURNS TRIGGER AS $$
BEGIN
    NEW.geom = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326);
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_poi_geom_trigger 
BEFORE INSERT OR UPDATE OF longitude, latitude ON poi 
FOR EACH ROW EXECUTE FUNCTION update_poi_geom();

-- =============================================================================
-- INSERTION DES DONNÉES DE RÉFÉRENCE
-- =============================================================================

-- Région Île-de-France
INSERT INTO region (nom, code) VALUES ('Île-de-France', 'IDF') ON CONFLICT (code) DO NOTHING;

-- Départements d'Île-de-France
INSERT INTO departement (nom, code, region_id) VALUES 
    ('Paris', '75', (SELECT id FROM region WHERE code = 'IDF')),
    ('Seine-et-Marne', '77', (SELECT id FROM region WHERE code = 'IDF')),
    ('Yvelines', '78', (SELECT id FROM region WHERE code = 'IDF')),
    ('Essonne', '91', (SELECT id FROM region WHERE code = 'IDF')),
    ('Hauts-de-Seine', '92', (SELECT id FROM region WHERE code = 'IDF')),
    ('Seine-Saint-Denis', '93', (SELECT id FROM region WHERE code = 'IDF')),
    ('Val-de-Marne', '94', (SELECT id FROM region WHERE code = 'IDF')),
    ('Val-d''Oise', '95', (SELECT id FROM region WHERE code = 'IDF'))
ON CONFLICT (code) DO NOTHING;

-- Catégories principales (10 catégories du projet)
INSERT INTO main_categorie (libelle, description, poids) VALUES 
    ('Patrimoine & Monuments', 'Sites historiques, châteaux, monuments', 0.9),
    ('Nature & Paysages', 'Parcs, jardins, espaces naturels', 3.5),
    ('Culture & Musées', 'Musées, galeries, centres culturels', 1.0),
    ('Sports & Loisirs', 'Activités sportives et de loisirs', 1.5),
    ('Gastronomie & Restauration', 'Restaurants, cafés, spécialités locales', 0.8),
    ('Shopping & Artisanat', 'Boutiques, marchés, artisans', 0.3),
    ('Bien-être & Santé', 'Spas, thermes, bien-être', 0.2),
    ('Famille & Enfants', 'Activités pour enfants et familles', 0.5),
    ('Transports touristiques', 'Croisières, trains touristiques', 0.7),
    ('Événements & Traditions', 'Festivals, fêtes locales', 0.6)
ON CONFLICT (libelle) DO NOTHING;

-- =============================================================================
-- VUES UTILES
-- =============================================================================

-- Vue pour les POI avec toutes leurs informations
CREATE OR REPLACE VIEW v_poi_complet AS
SELECT 
    p.id,
    p.libelle,
    p.description,
    p.longitude,
    p.latitude,
    p.h3_index,
    p.density_h3_r8,
    p.diversity_h3_r8,
    p.popularity,
    p.final_score,
    mc.libelle AS main_category,
    sc.libelle AS sub_category,
    sc.temps_visite,
    a.adresse_complete,
    a.code_postal,
    a.ville,
    c.nom AS commune,
    d.nom AS departement,
    p.is_active,
    p.created_at,
    p.updated_at
FROM poi p
LEFT JOIN main_categorie mc ON p.main_category_id = mc.id
LEFT JOIN sub_categorie sc ON p.sub_category_id = sc.id
LEFT JOIN adresse a ON p.adresse_id = a.id
LEFT JOIN commune c ON a.commune_id = c.id
LEFT JOIN departement d ON a.departement_id = d.id;

-- Vue pour les statistiques des avis par POI
CREATE OR REPLACE VIEW v_poi_avis_stats AS
SELECT 
    p.id AS poi_id,
    p.libelle,
    COUNT(a.id) AS nb_avis,
    AVG(a.rating) AS rating_moyen,
    MIN(a.rating) AS rating_min,
    MAX(a.rating) AS rating_max
FROM poi p
LEFT JOIN avis a ON p.id = a.poi_id
GROUP BY p.id, p.libelle;

-- =============================================================================
-- FONCTIONS UTILES
-- =============================================================================

-- Fonction pour rechercher les POI dans un rayon (en mètres)
CREATE OR REPLACE FUNCTION find_pois_in_radius(
    p_longitude FLOAT,
    p_latitude FLOAT,
    p_radius_meters INTEGER DEFAULT 5000
)
RETURNS TABLE (
    id INTEGER,
    libelle VARCHAR,
    distance_meters FLOAT,
    final_score FLOAT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        poi.id,
        poi.libelle,
        ST_Distance(
            poi.geom::geography,
            ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography
        ) AS distance_meters,
        poi.final_score
    FROM poi
    WHERE ST_DWithin(
        poi.geom::geography,
        ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography,
        p_radius_meters
    )
    AND poi.is_active = TRUE
    ORDER BY distance_meters;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_pois_in_radius IS 'Recherche les POI dans un rayon donné (en mètres)';

-- =============================================================================
-- FIN DU SCRIPT
-- =============================================================================
SELECT 'Base de données initialisée avec succès !' AS message;
