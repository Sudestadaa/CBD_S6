-- SEMANA 6

-- CASO 1:

SELECT
       v.id_profesional                                AS "ID",
       INITCAP(p.appaterno || ' ' ||
               p.apmaterno || ' ' ||
               p.nombre)                               AS "PROFESIONAL",
       SUM(CASE WHEN v.cod_sector = 3 THEN v.cant ELSE 0 END)
                                                    AS "NRO_ASESORIA_BANCA",
       TO_CHAR(SUM(CASE WHEN v.cod_sector = 3
                        THEN v.mto ELSE 0 END),
               '$999G999G999')                      AS "MONTO_TOTAL_BANCA",
       SUM(CASE WHEN v.cod_sector = 4 THEN v.cant ELSE 0 END)
                                                    AS "NRO_ASESORIA_RETAIL",
       TO_CHAR(SUM(CASE WHEN v.cod_sector = 4
                        THEN v.mto ELSE 0 END),
               '$999G999G999')                      AS "MONTO_TOTAL_RETAIL",
       SUM(v.cant)                                  AS "TOTAL_ASESORIAS",
       TO_CHAR(SUM(v.mto), '$999G999G999')          AS "TOTAL_HONORARIOS"
FROM (
       -- BANCA 
       SELECT p.id_profesional,
              e.cod_sector,
              COUNT(*)         AS cant,
              SUM(a.honorario) AS mto
       FROM   profesional p
              JOIN asesoria a ON a.id_profesional = p.id_profesional
              JOIN empresa  e ON e.cod_empresa   = a.cod_empresa
       WHERE  e.cod_sector = 3
       GROUP BY p.id_profesional, e.cod_sector

       UNION ALL

       -- RETAIL 
       SELECT p.id_profesional,
              e.cod_sector,
              COUNT(*),
              SUM(a.honorario)
       FROM   profesional p
              JOIN asesoria a ON a.id_profesional = p.id_profesional
              JOIN empresa  e ON e.cod_empresa   = a.cod_empresa
       WHERE  e.cod_sector = 4
       GROUP BY p.id_profesional, e.cod_sector
     ) v
     JOIN profesional p ON p.id_profesional = v.id_profesional
GROUP BY v.id_profesional, p.appaterno, p.apmaterno, p.nombre
HAVING COUNT(DISTINCT v.cod_sector) = 2
ORDER BY v.id_profesional ASC;



-- CASO 2:

drop table reporte_mes cascade CONSTRAINTS;

SELECT * FROM reporte_mes;

-- Creación tabla de reporte 
CREATE TABLE REPORTE_MES (
    ID_PROF              NUMBER(10),
    NOMBRE_COMPLETO      VARCHAR2(100),
    NOMBRE_PROFESION     VARCHAR2(60),
    NOM_COMUNA           VARCHAR2(60),
    NRO_ASESORIAS        NUMBER(5),
    MONTO_TOTAL_HONORARIOS NUMBER(15),
    PROMEDIO_HONORARIO   NUMBER(15,0),
    HONORARIO_MINIMO     NUMBER(15),
    HONORARIO_MAXIMO     NUMBER(15)
);


-- Poblamiento de la tabla a creada REPORTE_MES

INSERT INTO REPORTE_MES (
    ID_PROF,
    NOMBRE_COMPLETO,
    NOMBRE_PROFESION,
    NOM_COMUNA,
    NRO_ASESORIAS,
    MONTO_TOTAL_HONORARIOS,
    PROMEDIO_HONORARIO,
    HONORARIO_MINIMO,
    HONORARIO_MAXIMO
)
SELECT
    p.id_profesional                                                 AS ID_PROF,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre)    AS NOMBRE_COMPLETO,
    pr.nombre_profesion                                              AS NOMBRE_PROFESION,
    c.nom_comuna                                                     AS NOM_COMUNA,
    COUNT(*)                                                         AS NRO_ASESORIAS,
    SUM(a.honorario)                                                 AS MONTO_TOTAL_HONORARIOS,
    ROUND(AVG(a.honorario),0)                                        AS PROMEDIO_HONORARIO,
    MIN(a.honorario)                                                 AS HONORARIO_MINIMO,
    MAX(a.honorario)                                                 AS HONORARIO_MAXIMO
FROM profesional   p
     JOIN profesion pr ON pr.cod_profesion = p.cod_profesion
     JOIN comuna    c  ON c.cod_comuna     = p.cod_comuna
     JOIN asesoria  a  ON a.id_profesional = p.id_profesional
WHERE a.fin_asesoria BETWEEN
          ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),3)   
      AND LAST_DAY(ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),3))
GROUP BY
     p.id_profesional,
     p.appaterno, p.apmaterno, p.nombre,
     pr.nombre_profesion,
     c.nom_comuna
ORDER BY
     p.id_profesional ASC;
     


-- CASO 3:

-- Proceso de Cálculo de Honorarios ANTES de la modificación
SELECT
    SUM(a.honorario)          AS HONORARIO,
    p.id_profesional          AS ID_PROFESIONAL,
    p.numrun_prof             AS NUMRUN_PROF,
    p.sueldo                  AS SUELDO
FROM profesional p
     JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE a.fin_asesoria BETWEEN
          ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)  
      AND LAST_DAY(ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2))
GROUP BY
    p.id_profesional,
    p.numrun_prof,
    p.sueldo
ORDER BY
    p.id_profesional ASC;
    
    
-- Proceso de Cálculo de Honorarios DESPUÉS de la modificación
UPDATE profesional p
SET sueldo =
    ROUND(
        p.sueldo *
        (1 +
            CASE
                WHEN (
                        SELECT SUM(a.honorario)
                        FROM asesoria a
                        WHERE a.id_profesional = p.id_profesional
                          AND a.fin_asesoria BETWEEN
                                ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)
                            AND LAST_DAY(ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2))
                     ) < 1000000
                THEN 0.10
                WHEN (
                        SELECT SUM(a.honorario)
                        FROM asesoria a
                        WHERE a.id_profesional = p.id_profesional
                          AND a.fin_asesoria BETWEEN
                                ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)
                            AND LAST_DAY(ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2))
                     ) >= 1000000
                THEN 0.15
                ELSE 0
            END
        )
    , 0);
    
    
ROLLBACK;