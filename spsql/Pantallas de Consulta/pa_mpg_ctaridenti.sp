
/****************************************************************************/
/*	Archivo:			pa_mpg_ctaridenti.sp                                    */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_ctaridenti                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Luber Torres)                                              */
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
/*	PROPOSITO:	Consulta tarjetas de medio de pago por identificación de        */
/* cliente y, opcionalmente, filtradas por el tipo de participación (calpart).                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Luber Torres)        GPR-6544                        */
/*	     Creación inicial del SP                                                                            */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_ctaridenti;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_ctaridenti;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ctaridenti( -- Nomenclatura: pa_mpg_cidenti (Consulta específica, Identificación)
    -- Parámetros de entrada (Prefijo e_)
    IN e_identificacion_cliente VARCHAR(20),
    IN e_calpart VARCHAR(4)
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica del SP
    SELECT
        t.mp_pan AS tarjeta,
        t.mp_identcli AS identificacion,
        bb.eb_descripcion_estado AS estados,
        t.mp_calpart AS tipotar,
        t.mp_cuenta AS codcuenta,
        t.mp_identcli AS codcliente,
        p.p2_nombre AS nombre,
        p.p2_apelli1 AS apellido1,
        p.p2_apelli2 AS apellido2
    FROM
        emi_t_medio_pago_tarjeta t
    INNER JOIN
        emi_t_dato_persona_fisica p
        ON t.mp_identcli = p.p2_identcli
    LEFT JOIN
        emi_t_hist_esta_cta_tarj t_hist
        ON t.mp_pan = t_hist.he_tarj
    LEFT JOIN
        emi_h_estado_ctatarj_bb bb
        ON t_hist.he_est_act = bb.eb_id_estado
    WHERE
        t.mp_identcli = e_identificacion_cliente
        AND (t.mp_calpart = e_calpart OR e_calpart IS NULL);

END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_ctaridenti TO 'admin'@'%';





