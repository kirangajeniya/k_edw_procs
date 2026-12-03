
CREATE VIEW [rt].[trty_submis]
AS            
 ----------------------------------------------------------------------------  
-- Author: ?
-- Date:   ?
-- Description:  'Real time' view of TIRS data in AW_SRC.
--
-- Robert Mc Gonigle 09-Dec-2014 Added actrl_id and group_key fields.
--                               AccuRev 1094. INC0180999, CCB #4500.
-- 03/27/2015	Robert Mc Gonigle  Added decline_cd field.
--                               AccuRev 1351. INC0197249, CCB #4960.
----------------------------------------------------------------------------' 

SELECT 
			action_no ,
        assign_trty_key ,
        brkr_br_key ,
        brkr_contact_nm ,
        ced_br_key ,
        contract_nm ,
        eff_dt ,
        est_prem ,
        new_renewal_flg ,
        pro_xol_flg ,
        recvd_dt ,
        retention_amt ,
        rpt_ofc_cd ,
        sub_dept_key ,
        submis_key ,
        trty_lmt ,
        trty_or_fac_flg ,
        und_id ,
        renew_trty_no,
        renew_und_yr,
        create_dt,
        actrl_id,
        group_key,
        decline_cd
        FROM AW_SRC.tirs.trty_submis (NOLOCK)




