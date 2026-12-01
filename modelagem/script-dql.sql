USE AcalmaTEA;

-- =========================================================================
-- CONSULTAS INICIAIS (ETAPA ANTERIOR)
-- =========================================================================

SELECT 
    u.nome_usuario AS 'Usuário',
    r.data_hora AS 'Data do Registro',
    r.nivel_humor AS 'Nível de Humor (1-10)',
    r.motivo_gatilho AS 'Gatilho/Contexto'
FROM Usuario u
INNER JOIN RegistroHumor r ON u.id_usuario = r.id_usuario
ORDER BY r.data_hora DESC;

SELECT 
    u.nome_usuario AS 'Usuário',
    rec.nome_recompensa AS 'Recompensa Desbloqueada',
    ur.data_desbloqueio AS 'Data de Conquista'
FROM Usuario u
LEFT JOIN UsuarioRecompensa ur ON u.id_usuario = ur.id_usuario
LEFT JOIN Recompensa rec ON ur.id_recompensa = rec.id_recompensa
ORDER BY u.nome_usuario ASC, ur.data_desbloqueio DESC;

SELECT 
    u.nome_usuario AS 'Usuário',
    COUNT(ud.id_desafio) AS 'Desafios Concluídos'
FROM Usuario u
INNER JOIN UsuarioDesafio ud ON u.id_usuario = ud.id_usuario
GROUP BY u.id_usuario, u.nome_usuario
ORDER BY `Desafios Concluídos` DESC;

SELECT 
    e.nome_estrategia AS 'Estratégia',
    e.categoria AS 'Categoria',
    SUM(ue.quantidade_acessos) AS 'Total de Acessos Globais',
    COUNT(DISTINCT ue.id_usuario) AS 'Usuários Únicos'
FROM Estrategia e
INNER JOIN UsuarioEstrategia ue ON e.id_estrategia = ue.id_estrategia
GROUP BY e.id_estrategia, e.nome_estrategia, e.categoria
ORDER BY `Total de Acessos Globais` DESC;


-- =========================================================================
-- ETAPA 2: INVESTIGAÇÃO PRÉVIA PARA SANEAMENTO E EXPURGO
-- =========================================================================

-- INVESTIGAÇÃO PARA SANEAMENTO (UPDATES)

-- 1. Localizando 4 estratégias que herdaram o valor padrão (5 min) após a evolução da tabela:
SELECT id_estrategia, nome_estrategia, categoria, duracao_minutos 
FROM Estrategia 
WHERE duracao_minutos = 5;
-- Resultado encontrado:
-- id_estrategia | nome_estrategia                 | categoria   | duracao_minutos
-- 1             | Respiração Quadrada (4-4-4-4)   | Respiração  | 5
-- 2             | Chuva Suave na Floresta         | Áudio       | 5
-- 3             | Aterramento Sensorial 5-4-3-2-1 | Cognitivo   | 5
-- 4             | Guia de Pausa Visual            | Visual      | 5

-- 2. Localizando 2 usuários para atualização cadastral (inativação de conta e ajuste de suporte):
SELECT id_usuario, nome_usuario, nivel_suporte, ativo 
FROM Usuario 
WHERE nome_usuario LIKE '%Sofia%' OR nome_usuario LIKE '%Pedro%';
-- Resultado encontrado:
-- id_usuario | nome_usuario                 | nivel_suporte | ativo
-- 3          | Pedro Henrique (Resp. Carla) | 2             | 1
-- 4          | Sofia Almeida                | 2             | 1

-- 3. Localizando 2 registros de humor para ajuste de escala/descrição:
SELECT id_registro, id_usuario, nivel_humor, motivo_gatilho 
FROM RegistroHumor 
WHERE id_registro IN (2, 4);
-- Resultado encontrado:
-- id_registro | id_usuario | nivel_humor | motivo_gatilho
-- 2           | 2          | 4           | Mudança inesperada no horário da reunião da faculdade.
-- 4           | 4          | 7           | Ambiente tranquilo em casa após organizar a rotina do dia seguinte.


-- INVESTIGAÇÃO PARA EXPURGO (DELETES)

-- 1. Localizando 1 registro de humor duplicado/teste para remoção (Tabela filha sem dependentes):
SELECT id_registro, id_usuario, data_hora, motivo_gatilho 
FROM RegistroHumor 
WHERE id_registro = 6;
-- Resultado encontrado:
-- id_registro | id_usuario | data_hora           | motivo_gatilho
-- 6           | 1          | 2026-11-20 16:00:00 | Sensação de alívio após usar abafador e praticar respiração guiada.

-- 2. Localizando 1 vínculo de estratégia acessada por engano na tabela associativa:
SELECT id_usuario, id_estrategia, quantidade_acessos 
FROM UsuarioEstrategia 
WHERE id_usuario = 4 AND id_estrategia = 4;
-- Resultado encontrado:
-- id_usuario | id_estrategia | quantidade_acessos
-- 4          | 4             | 2

-- 3. Localizando 1 conquista de recompensa atribuída por erro de sistema na tabela associativa (sem tabelas filhas):
SELECT id_usuario, id_recompensa, data_desbloqueio 
FROM UsuarioRecompensa 
WHERE id_usuario = 2 AND id_recompensa = 1;
-- Resultado encontrado:
-- id_usuario | id_recompensa | data_desbloqueio
-- 2          | 1             | 2026-11-18 14:41:00


-- =========================================================================
-- ETAPA 3: RELATÓRIOS GERENCIAIS E ANÁLISES CRUZADAS
-- =========================================================================

-- 3.1. Relatório de Cruzamento Completo (INNER JOIN + ORDER BY duplo)
-- Pergunta de negócio: Quais desafios foram concluídos pelos usuários, qual a pontuação 
-- obtida e quando ocorreu a conclusão, priorizando as atividades mais recentes e de maior pontuação?
SELECT 
    u.nome_usuario AS 'Usuário',
    u.nivel_suporte AS 'Nível de Suporte',
    d.titulo AS 'Desafio Concluído',
    ud.pontos_ganhos AS 'Pontos Obtidos',
    ud.data_conclusao AS 'Data da Conclusão'
FROM Usuario u
INNER JOIN UsuarioDesafio ud ON u.id_usuario = ud.id_usuario
INNER JOIN Desafio d ON ud.id_desafio = d.id_desafio
ORDER BY ud.data_conclusao DESC, ud.pontos_ganhos DESC;
-- Resultado tabular: (Rode no Workbench após o Cenário 5 e 6 do DML e cole aqui o resultado)


-- 3.2. Relatório de Ociosidade ou Pendências (LEFT JOIN + WHERE ... IS NULL)
-- Pergunta de negócio: Quais usuários cadastrados na plataforma ainda não possuem 
-- nenhuma recompensa desbloqueada em seu perfil (para envio de incentivo)?
SELECT 
    u.id_usuario AS 'ID',
    u.nome_usuario AS 'Usuário Sem Conquistas',
    u.email AS 'E-mail de Contato',
    u.ativo AS 'Conta Ativa'
FROM Usuario u
LEFT JOIN UsuarioRecompensa ur ON u.id_usuario = ur.id_usuario
LEFT JOIN Recompensa r ON ur.id_recompensa = r.id_recompensa
WHERE ur.id_recompensa IS NULL
ORDER BY u.nome_usuario ASC;
-- Resultado tabular: (Rode no Workbench após o Cenário 5 e 6 do DML e cole aqui o resultado)


-- 3.3. Relatório de Indicadores e Agrupamento (INNER JOIN + GROUP BY + Funções de Agregação)
-- Pergunta de negócio: Qual é o engajamento por categoria de estratégia de autorregulação, 
-- considerando o total de acessos realizados, a média de duração em minutos e a quantidade de usuários únicos?
SELECT 
    e.categoria AS 'Categoria da Estratégia',
    SUM(ue.quantidade_acessos) AS 'Total de Acessos',
    COUNT(DISTINCT u.id_usuario) AS 'Usuários Únicos',
    ROUND(AVG(e.duracao_minutos), 1) AS 'Duração Média (min)'
FROM Estrategia e
INNER JOIN UsuarioEstrategia ue ON e.id_estrategia = ue.id_estrategia
INNER JOIN Usuario u ON ue.id_usuario = u.id_usuario
GROUP BY e.categoria
ORDER BY `Total de Acessos` DESC;
-- Resultado tabular: (Rode no Workbench após o Cenário 5 e 6 do DML e cole aqui o resultado)
