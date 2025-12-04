
/*****************************************************************************/
/*	Archivo:			pa_mpg_ccatalogo.sp                                  */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                 */
/*	Servidor: 			AWS                                                  */
/*	Stored procedure:	pa_mpg_ccatalogo                                     */
/*	Procesamiento:		BATCH                                                */
/*	Ult.ControlTarea:	GPR-6530                                             */
/*	Disenado por:		Iroute (Juan Choez)                                  */
/*	Fecha de escritura:	25/Ago/2025                                          */
/*	Ult.Referencia:		REF 1                                                */
/*****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/*****************************************************************************/
/*	PROPOSITO:	Obtiene registros específicos de la tabla de catálogos       */
/* basándose en el ID del catálogo y una lista de códigos separados por coma.*/
/*****************************************************************************/
/*	MODIFICACIONES:                                                          */
/*****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Juan Choez)        GPR-6530                     */
/*	     Creación inicial del SP                                             */
/*****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_ccatalogo;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_ccatalogo;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ccatalogo( -- Nomenclatura: pa_mpg_ccatalogo (Consulta específica, Catálogo)
    -- Parámetros de entrada (Prefijo e_)
    IN e_id_catalogo INT,
    IN e_codigos VARCHAR(255)
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica del SP
    SELECT
        s_descripcion_banco, -- Columna explícita
        s_codigo_banco       -- Columna explícita
    FROM
        adq_tc_m_catalogos
    WHERE
        i_id_catalogo = e_id_catalogo
        AND FIND_IN_SET(s_codigo_banco, e_codigos COLLATE utf8mb4_general_ci);
END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_ccatalogo TO 'admin'@'%';
