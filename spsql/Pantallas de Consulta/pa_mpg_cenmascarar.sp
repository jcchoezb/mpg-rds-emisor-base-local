/****************************************************************************/
/*	Archivo:			pa_mpg_cenmascarar.sp                                */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_cenmascarar                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-5610                                       */
/*	Disenado por:		Iroute (Stalin Consuegra)                                              */
/*	Fecha de escritura:	25/Ago/2025                                     */
/*	Ult.Referencia:		REF 1                                              */
/****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/****************************************************************************/
/*	PROPOSITO:	Determina y aplica la política de enmascaramiento al PAN        */
/* (número de tarjeta) basándose en los roles y permisos activos del usuario.                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Stalin Consuegra)        GPR-5610                        */
/*	     Creación inicial del SP estandarizado (pa_mpg_cenmascarar)                                                                            */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_cenmascarar;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cenmascarar;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cenmascarar( -- Nomenclatura: pa_mpg_cenmascarar (Consulta específica, Enmascarar)
	IN  e_usuario_id INT,
    IN  e_pan        VARCHAR(25),
    OUT s_pan        VARCHAR(25)
)
BEGIN
    -- Declaración de variables
    DECLARE v_char_mascara   CHAR;
    DECLARE v_num_mascara    INT;
    DECLARE v_num_bin        INT;
    DECLARE v_user_activo    INT;
    DECLARE v_tiene_rol_act  INT;
    DECLARE v_enmascarar     TINYINT;
    DECLARE v_mensaje        TEXT; -- Para manejo de errores

    -- Manejo de errores obligatorio (Estándar 4: Captura cualquier SQLEXCEPTION no manejada explícitamente)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Validaciones
    IF e_usuario_id IS NULL OR e_usuario_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'USUARIO_ID_INVALIDO';
    END IF;

    IF e_pan IS NULL OR CHAR_LENGTH(e_pan) < 12 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'PAN_INVALIDO';
    END IF;

    /* Usuario activo */
    SELECT
        COUNT(1)
    INTO
        v_user_activo
    FROM
        adq_m_seg_usuario
    WHERE
        us_id = e_usuario_id
        AND us_estado = 'A'
    LIMIT 1;

    IF v_user_activo = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'USUARIO_NO_EXISTE_O_INACTIVO';
    END IF;

    /* Validar que tenga roles activos */
    SELECT
        COUNT(1)
    INTO
        v_tiene_rol_act
    FROM
        adq_m_seg_rol_usuario ru
    INNER JOIN -- Uso de INNER JOIN
        adq_m_seg_rol ro
        ON ro.ro_id = ru.ru_idrol
    WHERE
        ru.ru_idusuario = e_usuario_id
        AND ru.ru_estado = 'A'
        AND ru.ru_fechainactivacion IS NULL
        AND ro.ro_estado = 'A';

    IF v_tiene_rol_act = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'USUARIO_SIN_ROL_ACTIVO';
    END IF;

    /* Política de enmascaramiento */
    SELECT
        COALESCE(MAX(ro.ro_enmascarar), 1)
    INTO
        v_enmascarar
    FROM
        adq_m_seg_rol_usuario ru
    INNER JOIN -- Uso de INNER JOIN
        adq_m_seg_rol ro
        ON ro.ro_id = ru.ru_idrol
    WHERE
        ru.ru_idusuario = e_usuario_id
        AND ru.ru_estado = 'A'
        AND ru.ru_fechainactivacion IS NULL
        AND ro.ro_estado = 'A';

    /* Parámetros activos (uso de SELECT INTO para inicializar) */
    SELECT
        COALESCE(pa_valor, v_char_mascara)
    INTO
        v_char_mascara
    FROM
        adq_tc_m_parametros
    WHERE
        pa_nombre='CHARMASK'
        AND pa_estado='A'
    ORDER BY
        pa_fecha_actualizacion DESC
    LIMIT 1;

    SELECT
        COALESCE(CAST(pa_valor AS UNSIGNED), v_num_mascara)
    INTO
        v_num_mascara
    FROM
        adq_tc_m_parametros
    WHERE
        pa_nombre='NUMMASK'
        AND pa_estado='A'
    ORDER BY
        pa_fecha_actualizacion DESC
    LIMIT 1;

    SELECT
        COALESCE(CAST(pa_valor AS UNSIGNED), v_num_bin)
    INTO
        v_num_bin
    FROM
        adq_tc_m_parametros
    WHERE
        pa_nombre='NUMBIN'
        AND pa_estado='A'
    ORDER BY
        pa_fecha_actualizacion DESC
    LIMIT 1;

    /* Resultado final: delega la decisión a la función oficial */
    SELECT
        fn_enmascarar(v_enmascarar, v_char_mascara, v_num_mascara, v_num_bin, e_pan)
    INTO
        s_pan;

END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cenmascarar TO 'admin'@'%';