/****************************************************************************/
/*	Archivo:		    pa_mpg_ideuda_rotativa.sp                           */
/*	Motor de Base:		MYSQL					                            */
/*	Base de datos:		db_tc_ods				                            */
/*	Aplicacion:		    Migración Credimatic	                            */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_ideuda_rotativa                              */
/*	Procesamiento:		BATCH 			                                    */
/*	Ult.ControlTarea:	GPR-6757                                            */
/*	Disenado por:		Iroute(F.Gomez)					                    */
/*	Fecha de escritura:	25/Ago/2025				                            */
/*	Ult.Referencia:		REF 1					                            */
/****************************************************************************/
/*						IMPORTANTE		                                    */
/*	"Este programa es parte de los paquetes bancarios propiedad de	        */
/*	BANCO BOLIVARIANO S.A.						                            */
/*	Su uso no autorizado queda expresamente prohibido asi como	            */
/*	cualquier alteracion o agregado hecho por alguno de sus		            */
/*	usuarios sin el debido consentimiento por escrito de la		            */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."	        */
/****************************************************************************/
/* PROPOSITO				                    */
/*	El propósito de este procedimiento es calcular y consolidar la deuda    */
/* rotativa de las cuentas, incluyendo saldos, capital e intereses por     */
/* vencer y vencidos, así como el detalle de los montos castigados y       */
/* vencidos por tramos de días, para la tabla 'emi_m_deuda_rotativa'.      */
/****************************************************************************/
/* MODIFICACIONES:							                                */
/* **************************************************************************/
/* REF  FECHA       AUTOR           RATIONAL                                */
/* 1  	2025-08-25  Iroute(F.Gomez) ????				                    */
/* Emision Inicial                                                     */
/*--------------------------------------------------------------------------*/
/****************************************************************************/
USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_ideuda_rotativa;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_ideuda_rotativa`()
BEGIN
    DECLARE v_fecha_proceso INT;
    DECLARE v_fecha_actual DATE;

    -- Clears the destination table before inserting new data
    TRUNCATE TABLE emi_m_deuda_rotativa;

    SELECT MAX(cu_processdate) INTO v_fecha_proceso
    FROM emi_t_cuenta_medio_pago;

    SET v_fecha_actual = CURRENT_DATE();

    INSERT INTO emi_m_deuda_rotativa (
        i_num_cuenta,
        i_id_fec_proceso,
        i_empresa,
        i_id_tip_cred,
        i_id_est_contable,
        i_id_cal_sib,
        i_dias_vcdo_total,
        m_saldo_favor,
        m_capital_x_vcer,
        m_capital_ngi,
        m_capital_rotativo,
        m_capital_vcdo,
        m_capital_castigado,
        m_int_rot_xvcr,
        m_int_dif_xvcr,
        m_int_rot_vcdo,
        m_int_dif_vcdo,
        m_int_mora_xvcr,
        m_int_mora_vcdo,
        m_cost_ope_xvcr,
        m_cost_ope_vcd,
        m_nd_terc_xvcr,
        m_nd_terc_vcd,
        m_cos_comi_xvcr,
        m_cos_comi_vcd,
        m_imp_xvcr,
        m_imp_vcd,
        m_costo_adic,
        m_demanda,
        m_contingente,
        m_cos_oper_dxvcr,
        m_nd_ter_dxvcr,
        m_comi_dxvcr,
        m_ope_dvcd,
        m_nd_ter_dvcd,
        m_comi_dvcd,
        m_int_rot,
        m_int_mora,
        m_provision,
        i_cap_vcdo_030,
        i_cap_vcdo_060,
        i_cap_vcdo_090,
        i_cap_vcdo_120,
        i_cap_vcdo_150,
        i_cap_vcdo_180,
        i_cap_vcdo_210,
        i_cap_vcdo_240,
        i_cap_vcdo_270,
        i_cap_vcdo_300,
        i_cap_vcdo_330,
        i_cap_vcdo_360,
        i_cap_vcdo_m360,
        i_int_vcdo_030,
        i_int_vcdo_060,
        i_int_vcdo_090,
        i_int_vcdo_120,
        i_int_vcdo_150,
        i_int_vcdo_180,
        i_int_vcdo_210,
        i_int_vcdo_240,
        i_int_vcdo_270,
        i_int_vcdo_300,
        i_int_vcdo_330,
        i_int_vcdo_360,
        i_int_vcdo_m360
    )
    SELECT
        cu.cu_cuenta AS i_num_cuenta,
        ods_f.i_id_fecha AS i_id_fec_proceso,
        cu.cu_codent AS i_empresa,
        cu.cu_subprodu AS i_id_tip_cred,
        CASE
            WHEN cu.cu_clasifcont = 'N' AND dac.ca_indcrefi = '00' THEN 1
            WHEN cu.cu_clasifcont = 'A' AND dac.ca_indcrefi = '01' THEN 2
            WHEN cu.cu_clasifcont = 'B' AND dac.ca_indcrefi = '02' THEN 3
            WHEN cu.cu_clasifcont = 'C' AND dac.ca_indcrefi = '03' THEN 4
            WHEN cu.cu_clasifcont = 'D' AND dac.ca_indcrefi = '04' THEN 5
            WHEN cu.cu_clasifcont = 'E' AND dac.ca_indcrefi = '05' THEN 6
            ELSE 0
        END AS i_id_est_contable,
        COALESCE(dac.ca_codestbcact, '') AS i_id_cal_sib,
        COALESCE(ic.ic_ndiasimpag, 0) AS i_dias_vcdo_total,
        (CASE WHEN lc.lc_sig_saldiscre1 = '-' THEN COALESCE(lc.lc_saldiscre1, 0) ELSE 0 END) + (CASE WHEN lc.lc_sig_saldiscrec1 = '-' THEN COALESCE(lc.lc_saldiscrec1, 0) ELSE 0 END) AS m_saldo_favor,
        GREATEST(0, COALESCE(dr.dr_impmin01, 0) - COALESCE(dr.dr_impapl01, 0)) AS m_capital_x_vcer,
        CASE
            WHEN cu.cu_indcastaut = '1' OR cu.cu_clasifcont = 'C' THEN 0
            ELSE COALESCE(dr.dr_imprec01, 0) - COALESCE(dr.dr_impapl01, 0)
        END AS m_capital_ngi,
        COALESCE(lc.lc_saldiscre1, 0) AS m_capital_rotativo,
        COALESCE(il_general.capital_vcdo, 0) AS m_capital_vcdo,
        COALESCE(cc.cc_importetot1, 0) - COALESCE(cc.cc_impapl1, 0) AS m_capital_castigado,
        GREATEST(0, COALESCE(dr.dr_impmin03, 0) - COALESCE(dr.dr_impapl03, 0)) AS m_int_rot_xvcr,
        COALESCE(ce.ce_impbrueco, 0) - COALESCE(ce.ce_impboneco, 0) AS m_int_dif_xvcr,
        COALESCE(il_general.introt_vcdo, 0) AS m_int_rot_vcdo,
        COALESCE(ci_last.ci_impbrueco, 0) - COALESCE(ci_last.ci_impboneco, 0) AS m_int_dif_vcdo,
        GREATEST(0, COALESCE(dr.dr_impmin06, 0) - COALESCE(dr.dr_impapl06, 0)) AS m_int_mora_xvcr,
        COALESCE(il_general.intmora_vcdo, 0) AS m_int_mora_vcdo,
        CASE
            WHEN dr.dr_tipimp04 = 4 THEN GREATEST(0, COALESCE(dr.dr_impmin04, 0) - COALESCE(dr.dr_impapl04, 0))
            ELSE 0
        END AS m_cost_ope_xvcr,
        COALESCE(il_general.costope_vcd, 0) AS m_cost_ope_vcd,
        CASE
            WHEN dr.dr_tipimp05 = 5 AND v_fecha_actual <= dr.dr_fecvenmov THEN
            COALESCE(dr.dr_impini05, 0) - COALESCE(dr.dr_impapl05, 0)
            ELSE 0
        END AS m_nd_terc_xvcr,
        COALESCE(il_general.ndterc_vcd, 0) AS m_nd_terc_vcd,
        CASE
            WHEN dr.dr_tipimp07 = 7 AND v_fecha_actual <= dr.dr_fecvenmov THEN
            COALESCE(dr.dr_impini07, 0) - COALESCE(dr.dr_impapl07, 0)
            ELSE 0
        END AS m_cos_comi_xvcr,
        COALESCE(il_general.comi_vcd, 0) AS m_cos_comi_vcd,
        GREATEST(0, COALESCE(dr.dr_impmin04, 0) - COALESCE(dr.dr_impapl04, 0)) AS m_imp_xvcr,
        COALESCE(il_general.imp_vcd, 0) AS m_imp_vcd,
        0.00 AS m_costo_adic,
        COALESCE(dac.ca_impdemandado, 0) AS m_demanda,
        COALESCE(dac.ca_impdotgen, 0) AS m_contingente,
        COALESCE(dr_det_ope.dr_impini04, 0) - COALESCE(dr_det_ope.dr_impapl04, 0) AS m_cos_oper_dxvcr,
        COALESCE(dr_det_nd.dr_impini05, 0) - COALESCE(dr_det_nd.dr_impapl05, 0) AS m_nd_ter_dxvcr,
        COALESCE(dr_det_comi.dr_impini07, 0) - COALESCE(dr_det_comi.dr_impapl07, 0) AS m_comi_dxvcr,
        COALESCE(il_general.ope_dvcd, 0) AS m_ope_dvcd,
        COALESCE(il_general.ndter_dvcd, 0) AS m_nd_ter_dvcd,
        COALESCE(il_general.comi_dvcd, 0) AS m_comi_dvcd,
        COALESCE(cm_introt.cm_impapleco, 0) * (1 + COALESCE(cm_introt.cm_porint, 0)) AS m_int_rot,
        COALESCE(cu.cu_intgenmora, 0) AS m_int_mora,
        COALESCE(dac.ca_provriesact, 0) AS m_provision,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) <= 30 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_030,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 30 AND COALESCE(ic.ic_ndiasimpag, 0) <= 60 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_060,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 60 AND COALESCE(ic.ic_ndiasimpag, 0) <= 90 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_090,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 90 AND COALESCE(ic.ic_ndiasimpag, 0) <= 120 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_120,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 120 AND COALESCE(ic.ic_ndiasimpag, 0) <= 150 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_150,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 150 AND COALESCE(ic.ic_ndiasimpag, 0) <= 180 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_180,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 180 AND COALESCE(ic.ic_ndiasimpag, 0) <= 210 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_210,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 210 AND COALESCE(ic.ic_ndiasimpag, 0) <= 240 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_240,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 240 AND COALESCE(ic.ic_ndiasimpag, 0) <= 270 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_270,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 270 AND COALESCE(ic.ic_ndiasimpag, 0) <= 300 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_300,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 300 AND COALESCE(ic.ic_ndiasimpag, 0) <= 330 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_330,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 330 AND COALESCE(ic.ic_ndiasimpag, 0) <= 360 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_360,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 360 THEN COALESCE(il_general.capital_vcdo, 0) ELSE 0 END AS i_cap_vcdo_m360,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) <= 30 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_030,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 30 AND COALESCE(ic.ic_ndiasimpag, 0) <= 60 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_060,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 60 AND COALESCE(ic.ic_ndiasimpag, 0) <= 90 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_090,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 90 AND COALESCE(ic.ic_ndiasimpag, 0) <= 120 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_120,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 120 AND COALESCE(ic.ic_ndiasimpag, 0) <= 150 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_150,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 150 AND COALESCE(ic.ic_ndiasimpag, 0) <= 180 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_180,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 180 AND COALESCE(ic.ic_ndiasimpag, 0) <= 210 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_210,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 210 AND COALESCE(ic.ic_ndiasimpag, 0) <= 240 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_240,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 240 AND COALESCE(ic.ic_ndiasimpag, 0) <= 270 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_270,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 270 AND COALESCE(ic.ic_ndiasimpag, 0) <= 300 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_300,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 300 AND COALESCE(ic.ic_ndiasimpag, 0) <= 330 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_330,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 330 AND COALESCE(ic.ic_ndiasimpag, 0) <= 360 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_360,
        CASE WHEN COALESCE(ic.ic_ndiasimpag, 0) > 360 THEN COALESCE(il_general.introt_vcdo, 0) ELSE 0 END AS i_int_vcdo_m360
    FROM
        emi_t_cuenta_medio_pago AS cu
    INNER JOIN
        ods_emi_fecha AS ods_f ON ods_f.i_cod_fec_visualizacion = cu.cu_processdate
    LEFT JOIN
        emi_t_dato_adic_contrato AS dac ON cu.cu_codent = dac.ca_codent
        AND cu.cu_centalta = dac.ca_centalta
        AND cu.cu_cuenta = dac.ca_cuenta
        AND dac.ca_tiporeg = 'CA'
        AND cu.cu_numorden = dac.ca_numorden
        AND dac.ca_processdate = v_fecha_proceso
    LEFT JOIN
        emi_t_contrato_impagado AS ic ON cu.cu_codent = ic.ic_codent
        AND cu.cu_centalta = ic.ic_centalta
        AND cu.cu_cuenta = ic.ic_cuenta
        AND ic.ic_tiporeg = 'IC'
        AND cu.cu_numorden = ic.ic_numorden
        AND ic.ic_processdate = v_fecha_proceso
    LEFT JOIN
        emi_t_desg_x_lin_ult_reci AS dr ON cu.cu_codent = dr.dr_codent
        AND cu.cu_centalta = dr.dr_centalta
        AND cu.cu_cuenta = dr.dr_cuenta
        AND dr.dr_tiporeg = 'DR'
        AND cu.cu_numorden = dr.dr_numorden
        AND dr.dr_processdate = v_fecha_proceso
    LEFT JOIN
        emi_t_limite_cuenta AS lc ON cu.cu_codent = lc.lc_codent
        AND cu.cu_centalta = lc.lc_centalta
        AND cu.cu_cuenta = lc.lc_cuenta
        AND lc.lc_tiporeg = 'LC'
        AND cu.cu_numorden = lc.lc_numorden
        AND lc.lc_processdate = v_fecha_proceso
    LEFT JOIN (
        SELECT
            il_codent,
            il_centalta,
            il_cuenta,
            il_tiporeg,
            il_numorden,
            il_processdate,
            SUM(CASE WHEN il_tipimp = 1 THEN il_importe - il_impapl ELSE 0 END) AS capital_vcdo,
            SUM(CASE WHEN il_tipimp = 2 THEN il_importe - il_impapl ELSE 0 END) AS introt_vcdo,
            SUM(CASE WHEN il_tipimp = 4 THEN il_importe - il_impapl ELSE 0 END) AS intmora_vcdo,
            SUM(CASE WHEN il_tipimp = 5 THEN il_importe - il_impapl ELSE 0 END) AS costope_vcd,
            SUM(CASE WHEN il_tipimp = 6 THEN il_importe - il_impapl ELSE 0 END) AS ndterc_vcd,
            SUM(CASE WHEN il_tipimp = 8 THEN il_importe - il_impapl ELSE 0 END) AS comi_vcd,
            SUM(CASE WHEN il_tipimp = 9 THEN il_importe - il_impapl ELSE 0 END) AS imp_vcd,
            SUM(CASE WHEN il_tipimp = 5 THEN il_importe - il_impapl ELSE 0 END) AS ope_dvcd,
            SUM(CASE WHEN il_tipimp = 6 THEN il_importe - il_impapl ELSE 0 END) AS ndter_dvcd,
            SUM(CASE WHEN il_tipimp = 8 THEN il_importe - il_impapl ELSE 0 END) AS comi_dvcd
        FROM emi_t_desg_contr_impaga
        WHERE il_processdate = v_fecha_proceso
        GROUP BY
            il_codent,
            il_centalta,
            il_cuenta,
            il_tiporeg,
            il_numorden,
            il_processdate
    ) AS il_general ON cu.cu_codent = il_general.il_codent
        AND cu.cu_centalta = il_general.il_centalta
        AND cu.cu_cuenta = il_general.il_cuenta
        AND il_general.il_tiporeg = 'IL'
        AND cu.cu_numorden = il_general.il_numorden
    LEFT JOIN
        emi_t_cartera_congelada AS cc ON cu.cu_codent = cc.cc_codent
        AND cu.cu_centalta = cc.cc_centalta
        AND cu.cu_cuenta = cc.cc_cuenta
        AND cc.cc_tiporeg = 'CC'
        AND cu.cu_numorden = cc.cc_numorden
        AND cc.cc_processdate = v_fecha_proceso
    LEFT JOIN
        emi_t_co_ec_a_comp_cuota AS ce ON cu.cu_codent = ce.ce_codent
        AND cu.cu_centalta = ce.ce_centalta
        AND cu.cu_cuenta = ce.ce_cuenta
        AND ce.ce_processdate = v_fecha_proceso
        AND ce.ce_tipimp = 3
    LEFT JOIN
        emi_t_concepto_economico AS cm_introt ON cu.cu_codent = cm_introt.cm_codent
        AND cu.cu_centalta = cm_introt.cm_centalta
        AND cu.cu_cuenta = cm_introt.cm_cuenta
        AND cm_introt.cm_tiporeg = 'CM'
        AND cu.cu_numorden = cm_introt.cm_numorden
        AND cm_introt.cm_processdate = v_fecha_proceso
        AND cm_introt.cm_tipimp = 2
    LEFT JOIN
        emi_t_desg_x_lin_ult_reci AS dr_det_ope ON cu.cu_codent = dr_det_ope.dr_codent
        AND cu.cu_centalta = dr_det_ope.dr_centalta
        AND cu.cu_cuenta = dr_det_ope.dr_cuenta
        AND dr_det_ope.dr_tiporeg = 'DR'
        AND cu.cu_numorden = dr_det_ope.dr_numorden
        AND dr_det_ope.dr_processdate = v_fecha_proceso
        AND dr_det_ope.dr_tipimp04 = 4
    LEFT JOIN
        emi_t_desg_x_lin_ult_reci AS dr_det_nd ON cu.cu_codent = dr_det_nd.dr_codent
        AND cu.cu_centalta = dr_det_nd.dr_centalta
        AND cu.cu_cuenta = dr_det_nd.dr_cuenta
        AND dr_det_nd.dr_tiporeg = 'DR'
        AND cu.cu_numorden = dr_det_nd.dr_numorden
        AND dr_det_nd.dr_processdate = v_fecha_proceso
        AND dr_det_nd.dr_tipimp05 = 5
    LEFT JOIN
        emi_t_desg_x_lin_ult_reci AS dr_det_comi ON cu.cu_codent = dr_det_comi.dr_codent
        AND cu.cu_centalta = dr_det_comi.dr_centalta
        AND cu.cu_cuenta = dr_det_comi.dr_cuenta
        AND dr_det_comi.dr_tiporeg = 'DR'
        AND cu.cu_numorden = dr_det_comi.dr_numorden
        AND dr_det_comi.dr_processdate = v_fecha_proceso
        AND dr_det_comi.dr_tipimp07 = 7
    LEFT JOIN (
        SELECT
            ci_codent,
            ci_centalta,
            ci_cuenta,
            ci_tiporeg,
            ci_numorden,
            ci_processdate,
            ci_tipimp,
            ci_impbrueco,
            ci_impboneco,
            MAX(ci_nummovimp) AS max_nummovimp
        FROM
            emi_t_c_e_mov_reci_impag
        WHERE
            ci_processdate = v_fecha_proceso
        GROUP BY
            ci_codent,
            ci_centalta,
            ci_cuenta,
            ci_tiporeg,
            ci_numorden,
            ci_processdate,
            ci_tipimp
    ) AS ci_last ON cu.cu_codent = ci_last.ci_codent
        AND cu.cu_centalta = ci_last.ci_centalta
        AND cu.cu_cuenta = ci_last.ci_cuenta
        AND ci_last.ci_tiporeg = 'CI'
        AND cu.cu_numorden = ci_last.ci_numorden
        AND ci_last.ci_tipimp = 3
    LEFT JOIN
        emi_t_movi_recibo_impaga AS mi ON cu.cu_codent = mi.mi_codent
        AND cu.cu_centalta = mi.mi_centalta
        AND cu.cu_cuenta = mi.mi_cuenta
        AND mi.mi_tiporeg = 'MI'
        AND cu.cu_numorden = mi.mi_numorden
        AND mi.mi_processdate = v_fecha_proceso;

    -- Commit the changes
    COMMIT;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ideuda_rotativa TO `admin`@`%`;















