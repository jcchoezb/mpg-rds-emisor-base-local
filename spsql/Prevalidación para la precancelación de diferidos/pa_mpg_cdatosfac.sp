/****************************************************************************/
/*	Archivo:			pa_mpg_cdatosfac.sp                                  */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                 */
/*	Servidor: 			AWS                                                  */
/*	Stored procedure:	pa_mpg_cdatosfac                                     */
/*	Procesamiento:		BATCH                                                */
/*	Ult.ControlTarea:	GPR-6566                                             */
/*	Disenado por:		Iroute (Juan Choez)                                  */
/*	Fecha de escritura:	25/Ago/2025                                          */
/*	Ult.Referencia:		REF 1                                                */
/*****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/*****************************************************************************/
/*	PROPOSITO:	Obtiene las fechas de la última y anterior facturación para  */
/*  un contrato específico.                                                  */
/*****************************************************************************/
/*	MODIFICACIONES:                                                          */
/*****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Juan Choez)        GPR-6566                     */
/*	     Creación inicial del SP                                             */
/*****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria 2.
DROP PROCEDURE IF EXISTS pa_mpg_cdatosfac;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cdatosfac;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cdatosfac( -- Nomenclatura 3: pa_mpg_c + datosfac
    -- Parámetros de entrada (Prefijo e_)
    IN e_codent CHAR(4),
    IN e_cuenta VARCHAR(12),
    -- Parámetros de salida (Prefijo s_)
    OUT s_fecultfac DATE,
    OUT s_fecantfac DATE
)
BEGIN
    -- Declaración de variables (Estándar 4)
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica del SP
    SELECT
        ca_fecultfac,
        ca_fecantfac
    INTO
        s_fecultfac, -- Uso de prefijo s_
        s_fecantfac   -- Uso de prefijo s_
    FROM
        emi_t_dato_adic_contrato
    WHERE
        ca_codent = e_codent -- Uso de prefijo e_
        AND ca_cuenta = e_cuenta -- Uso de prefijo e_
    LIMIT 1;

END ;;
DELIMITER ;

-- Estructura Obligatoria 2.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cdatosfac TO 'admin'@'%';