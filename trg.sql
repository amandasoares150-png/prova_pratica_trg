CREATE TABLE jogadores (
    id_jogador SERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    senha TEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ativo'
        CHECK (status IN ('ativo', 'inativo', 'banido'))
);

CREATE TABLE modalidades (
    id_modalidade SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE,
    categoria VARCHAR(50) NOT NULL
);

CREATE TABLE torneios (
    id_torneio SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim DATE NOT NULL,
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('inscricoes', 'andamento', 'finalizado')),
    CHECK (data_fim >= data_inicio)
);

CREATE TABLE partidas (
    id_partida SERIAL PRIMARY KEY,
    titulo VARCHAR(100) NOT NULL,
    id_jogador INT NOT NULL,
    id_modalidade INT NOT NULL,
    id_torneio INT NOT NULL,
    data_agendamento TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'agendada'
        CHECK (status IN ('agendada', 'andamento', 'finalizada', 'cancelada')),
    data_criacao TIMESTAMP,

    FOREIGN KEY (id_jogador)
        REFERENCES jogadores(id_jogador),

    FOREIGN KEY (id_modalidade)
        REFERENCES modalidades(id_modalidade),

    FOREIGN KEY (id_torneio)
        REFERENCES torneios(id_torneio)
);

CREATE TABLE historico_partidas (
    id_historico SERIAL PRIMARY KEY,
    id_partida INT NOT NULL,
    descricao TEXT NOT NULL,
    data_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_partida)
        REFERENCES partidas(id_partida)
);

INSERT INTO jogadores (nickname, email, senha, status) VALUES
('Felipe', 'felipe@gmail.com', '123', 'ativo'),
('Cleder', 'cleder@gmail.com', '456', 'ativo'),
('Willer', 'willer@gmail.com', '789', 'banido');

INSERT INTO modalidades (nome, categoria)VALUES
('Valorant', 'FPS'),
('League of Legends', 'MOBA'),
('Rocket League', 'Esportes');

INSERT INTO torneios (nome, data_inicio, data_fim, status) VALUES
('Torneio de Inverno', '2026-11-20', '2026-12-10', 'andamento'),
('Arena Gamer', '2026-12-01', '2026-12-20', 'inscricoes'),
('E-sports Brasil', '2026-12-05', '2026-12-15', 'inscricoes');


INSERT INTO partidas (titulo, id_jogador, id_modalidade, id_torneio, data_agendamento, status) VALUES
('Final Valorant', 1, 1, 1, '2026-12-01 14:00', 'agendada'),
('Confronto LOL', 2, 2, 2, '2026-12-03 16:00', 'agendada'),
('Partida Rocket League', 1, 3, 3, '2026-12-05 18:00', 'agendada');

CREATE OR REPLACE FUNCTION fn_buscar_jogadores(termo TEXT)
RETURNS TABLE (
    id_jogador INT,
    nickname VARCHAR,
    email VARCHAR,
    status VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        j.id_jogador,
        j.nickname,
        j.email,
        j.status
    FROM jogadores j
    WHERE j.nickname ILIKE '%' || termo || '%'
       OR j.email ILIKE '%' || termo || '%';
END;
$$;

CREATE OR REPLACE FUNCTION fn_validar_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM jogadores
        WHERE id_jogador = NEW.id_jogador
          AND status = 'ativo'
    ) THEN
        RAISE EXCEPTION 'O jogador deve estar ativo para cadastrar uma partida.';
    END IF;

    NEW.data_criacao := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_partida
BEFORE INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_partida();

CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO historico_partidas (id_partida, descricao)
    VALUES (NEW.id_partida, 'Partida cadastrada');

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_registrar_historico
AFTER INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();

CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    j.nickname,
    p.titulo AS titulo_partida,
    m.categoria,
    p.data_agendamento,
    p.status
FROM partidas p
INNER JOIN jogadores j
    ON j.id_jogador = p.id_jogador
INNER JOIN modalidades m
    ON m.id_modalidade = p.id_modalidade;

CREATE OR REPLACE VIEW vw_cronograma_partidas AS
SELECT
    p.id_partida,
    p.titulo,
    p.data_agendamento,
    p.status,
    j.nickname AS jogador_responsavel,
    p.data_agendamento::DATE - CURRENT_DATE AS dias_restantes
FROM partidas p
INNER JOIN jogadores j
    ON j.id_jogador = p.id_jogador;

SELECT * FROM jogadores;

SELECT * FROM modalidades;

SELECT * FROM torneios;

SELECT * FROM partidas;

SELECT * FROM historico_partidas;

SELECT * FROM vw_painel_principal;

SELECT * FROM vw_cronograma_partidas
ORDER BY data_agendamento ASC;

SELECT * FROM fn_buscar_jogadores('Felipe');