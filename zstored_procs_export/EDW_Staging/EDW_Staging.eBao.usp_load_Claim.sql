-- Database: EDW_Staging
-- Schema: eBao
-- Procedure: usp_load_Claim


CREATE PROCEDURE eBao.usp_load_Claim
AS

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 

	
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'EBAO';
	
		DECLARE @DaysToStage INT,@stagingdate DATETIME
		SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_days_to_stage'
		SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)

    	TRUNCATE TABLE EDW_Staging.eBao.Claim;

        BEGIN TRANSACTION; 
			
        INSERT  INTO EDW_Staging.eBao.Claim (
						   region_source, 	
						   CLM_CD,
                           CLM_NAME,
                           CLM_MST_REF,
                           MSTR_PLCY_CD,
                           CLM_TYPE_CD,
                           CLM_STAT_CD,
                           LOSS_BRKR_REF1,
                           LOSS_BRKR_REF2,
                           DT_LOSS_FROM,
                           DT_LOSS_TO,
                           EVNT_DT,
                           ADVSD_DT,
                           ATTACH_DT,
                           DT_LAST_MVMT,
                           DT_LAST_SEEN,
                           NEXT_REV_DT,
                           DT_LAST_UPDT,
                           CLM_CLSD_DT,
                           DT_LOSS_QUAL_CD,
                           LVL1_CAT_CD,
                           LVL2_CAT_CD,
                           LVL3_CAT_CD,
                           HNDL_BRANCH_CD,
                           ORGN_BRANCH_CD,
                           SBRGTN_CD,
                           DNL_REASON_CD,
                           ACTN_CD,
                           CLM_HNDLR_CD,
                           EMP_CLM_HNDLR_CD,
                           INTGRTD_OCC_CD,
                           NRTV_GRP_CD,
                           CLMT_CD,
                           LOSS_BRKR_CD,
                           ASSRD_CD,
                           USR_LAST_UPDT_CD,
                           LOSS_AREA_CD,							
						   LOSS_CAUSE_CD ,
                           LOSS_ANLYS2_CD,
                           LOSS_ANLYS3_CD,
                           LOSS_ANLYS4_CD,
                           ADVICE_TYPE_QUALIFIER,
                           DIARY_DUE_DT,
                           DIARY_FREQ,
                           DIARY_EMPLOYEE_NM,
						   CLAIMANT_REOPENED_DT,
						   source_key,
						   policy_system)

				SELECT DISTINCT 
						FORMAT(CLAIM.region_Source,'00') AS region_source,  
						CONCAT_WS('-', CAST(CLAIM.CLAIM_NO AS VARCHAR), CAST(SUBCLAIM.SEQ_NO AS VARCHAR))  AS CLM_CD,
						CAST(ISNULL(CLAIM.ACCIDENT_DESC,'-9999') AS VARCHAR(200)) AS CLM_NAME,
						CLAIM.CLAIM_NO  AS CLM_MST_REF,
						CASE
							-- Genius Master_Policy_Update
 							 When POLICY.policy_system = 'Genius' then GMast.SectionDetailCode
							 WHEN CLAIM.region_source = 2 THEN POLICY.AW_POLICY_ID + '_' + RTRIM(SUBCLAIM.business_class) + '_' + ISNULL(lob.anlyc1,'0')
						     WHEN CLAIM.region_source = 3 THEN POLICY.AW_POLICY_ID+ '_' + RTRIM(SUBCLAIM.business_class) + '_' + ISNULL(tau.prfcde,'0')
							 WHEN CLAIM.region_source = 1 AND POLICY.organ_id ='370000004'THEN POLICY.AW_POLICY_ID+ '_' + RTRIM(SUBCLAIM.business_class) + '_' + ISNULL(tlb.prfcde,'0')
							 WHEN CLAIM.region_source = 1 THEN POLICY.AW_POLICY_ID+ '_' + RTRIM(SUBCLAIM.business_class) + '_' + ISNULL(tsg.prfcde,'0')
							 
						     ELSE POLICY.AW_POLICY_ID + '_' + RTRIM(SUBCLAIM.business_class) END AS MSTR_PLCY_CD,
						1 AS  CLM_TYPE_CD,
						CASE SUBCLAIM.STATUS_CODE
							WHEN 'OPEN' THEN '1'
							WHEN 'REOPEN' THEN '2'
							WHEN 'CLOSED' THEN '4' 
							ELSE SUBCLAIM.STATUS_CODE
						END AS CLM_STAT_CD,
						IIF(ISNULL(CLAIM.BROKER_REFERNCE,'')='','-9999',CLAIM.BROKER_REFERNCE)  AS LOSS_BRKR_REF1,
						'-9999' AS LOSS_BRKR_REF2,
						CONVERT (VARCHAR(40),CLAIM.ACCIDENT_TIME, 101) AS DT_LOSS_FROM,
						CONVERT (VARCHAR(40),CLAIM.ACCIDENT_TIME, 101) AS DT_LOSS_TO,
						CONVERT (VARCHAR(40),CLAIM.ACCIDENT_TIME, 101) AS EVNT_DT,
						CONVERT (VARCHAR(40),CLAIM.NOTICE_TIME, 101)  AS ADVSD_DT,
						CONVERT (VARCHAR(40),CLAIM.REGISTER_TIME, 101)AS ATTACH_DT,
						CONVERT (VARCHAR(40), (SELECT Max(v) FROM (VALUES (movements.pmt_date),(movements.res_date),('1900-01-01')) AS value(v)), 101) AS DT_LAST_MVMT, --CDP-91
						CONVERT (VARCHAR(40), (SELECT Max(v) FROM (VALUES (subclaim.status_change_time),(CLAIM.UPDATE_TIME), (SUBCLAIM.UPDATE_TIME), (diarysubclaim.UPDATE_TIME),(diarysubclaim.UPDATE_TIME),(party.UPDATE_TIME),(movements.pmt_date),(movements.res_date),(SUBCLAIM_HISTORY.UPDATE_TIME),(SUBCLAIM_HISTORY2.UPDATE_TIME),(note.update_time),(subclaimnote.update_time),(task.update_time),('01/01/1900')) AS value(v)) , 101) AS DT_LAST_SEEN ,--CDP-174
						CONVERT (VARCHAR(40), COALESCE(diarysubclaim.DUE_DATE,diaryclaim.DUE_DATE), 101)AS NEXT_REV_DT ,
						CONVERT (VARCHAR(40), (SELECT Max(v) FROM (VALUES (claim.update_time),(subclaim.update_time),('1900-01-01')) AS value(v)), 101)   AS DT_LAST_UPDT,
						CASE WHEN SUBCLAIM.STATUS_CODE = 'CLOSED'
							 THEN CONVERT(VARCHAR(40), SUBCLAIM_HISTORY2.insert_time, 101)
							 ELSE '01/01/1900'
						END AS CLM_CLSD_DT ,
						'-9999' AS DT_LOSS_QUAL_CD,
						'-9999' AS LVL1_CAT_CD, 
						ISNULL(CASE WHEN CLAIM.region_source = 1 THEN CLAIM.ACCIDENT_CODE ELSE CLAIM.accident_code+'_'+FORMAT(claim.region_Source,'00')  END,'-9999') AS LVL2_CAT_CD,
						'-9999' AS LVL3_CAT_CD, 
						CASE
							-- Genius HNDL_BRANCH_CD
							  When POLICY.policy_system = 'Genius' then  BM.SUNBranch
							  WHEN [CLAIM].region_source = 01 AND POLICY.organ_id ='370000004' THEN 'LABUAN'
						      WHEN [CLAIM].region_source = 01 THEN 'SINGAST'
							  WHEN [CLAIM].region_source = 02 THEN 'HNGKAST'
						      WHEN [CLAIM].region_source = 03 THEN 'AUS'
						     ELSE ISNULL(dbr.MappedBranchCode,'-9999') END AS HNDL_BRANCH_CD, 
						CASE 
						-- Genius ORGN_BRANCH_CD
							  When POLICY.policy_system = 'Genius' then  BM.SUNBranch
							  WHEN [CLAIM].region_source = 01 AND POLICY.organ_id ='370000004' THEN 'LABUAN'
						      WHEN [CLAIM].region_source = 01 THEN 'SINGAST'
							  WHEN [CLAIM].region_source = 02 THEN 'HNGKAST'
						      WHEN [CLAIM].region_source = 03 THEN 'AUS'
							  
						     ELSE COALESCE(dborigbr.MappedBranchCode,dbr.MappedBranchCode,'-9999') END AS ORGN_BRANCH_CD, 
						ISNULL('SU'+SUBCLAIM.is_subrogation,'-9999') AS SBRGTN_CD,
						'-9999' AS DNL_REASON_CD,
						CASE WHEN SUBCLAIM.SEVERITY_CODE IS NULL THEN '-9999' 
						ELSE 'CS'+CASE LEFT(TRIM(SUBCLAIM.SEVERITY_CODE),1)  WHEN '1' THEN 'R'
																			 WHEN '2' THEN 'P'
																			 WHEN '3' THEN 'C'
																			 WHEN '4' THEN 'B'
																			 WHEN '5' THEN 'A'
																			 WHEN '6' THEN 'N'
																			 WHEN '7' THEN 'D'
																			 WHEN '8' THEN 'X'
																			ELSE LEFT(TRIM(SUBCLAIM.SEVERITY_CODE),1)
									END
						END AS ACTN_CD,
						IIF(SUBCLAIM.region_source=1,CAST(SUBCLAIM.OWNER_ID AS VARCHAR(20)),CAST(SUBCLAIM.OWNER_ID AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00')) AS CLM_HNDLR_CD,
						'-9999' AS EMP_CLM_HNDLR_CD,
						'-9999' AS INTGRTD_OCC_CD,
						'-9999' AS NRTV_GRP_CD,
						CASE WHEN SUBCLAIM.region_Source = 1 THEN CAST(SUBCLAIM.claimant_id AS VARCHAR(30)) ELSE CAST(SUBCLAIM.claimant_id AS VARCHAR(30))+'_'+FORMAT(SUBCLAIM.region_source,'00','en-US')  END AS CLMT_CD,
						ISNULL(CASE 
									-- Genius
									When POLICY.policy_system = 'Genius' then GMast.LOSS_BRKR_CD
									WHEN policy.region_Source = 1 AND POLICY.organ_id ='370000004'THEN 'PLB'
						            WHEN policy.region_Source = 1 THEN 'PSG'
									WHEN policy.region_Source = 2 THEN 'PHK'
									WHEN policy.region_Source = 3 THEN 'PAU'
									ELSE ''
									END+policy.broker_id,'-9999') AS LOSS_BRKR_CD,
						--ASSRD_CD,
						-- Genius
						Case When POLICY.policy_system = 'Genius' then GMast.ASSRD_CD Else '-9999' End as ASSRD_CD,
						CASE WHEN claim.region_source = 1 THEN CAST(CLAIM.UPDATE_BY AS VARCHAR) ELSE CAST(CLAIM.UPDATE_BY AS VARCHAR)+'_'+FORMAT(SUBCLAIM.region_Source,'00') END AS USR_LAST_UPDT_CD,
						CASE WHEN ADDRESS.COUNTRY = 'US' AND TRIM(ADDRESS.[state]) IN ('NA','na','Not applicable','not available') THEN '-9999'
		                                     WHEN ADDRESS.COUNTRY = 'US' AND LEN(TRIM(ADDRESS.[state])) = 0 THEN '-9999'
		                                     WHEN ADDRESS.COUNTRY  = 'US' THEN ISNULL(IIF(LEN(ADDRESS.STATE) >2, cm.MappedCountryCode,ADDRESS.STATE),cm.MappedCountryCode)
						ELSE ISNULL(cm.MappedCountryCode,'-9999')
						END AS LOSS_AREA_CD,
						CASE WHEN CLAIM.region_source = 1 THEN ISNULL(CLAIM.LOSS_CAUSE,'-9999') ELSE claim.loss_cause+'_'+FORMAT(CLAIM.region_source,'00') END  AS LOSS_CAUSE_CD,
						'-9999'AS LOSS_ANLYS2_CD,
						'-9999' AS LOSS_ANLYS3_CD,
						'-9999' AS LOSS_ANLYS4_CD,
						'-9999' AS ADVICE_TYPE_QUALIFIER,
						CONVERT (VARCHAR(40),COALESCE(diarysubclaim.DUE_DATE,diaryclaim.DUE_DATE),101) AS DIARY_DUE_DT,
						'-9999' AS DIARY_FREQ,
						'-9999' AS DIARY_EMPLOYEE_NM,
						CONVERT(VARCHAR(40), SUBCLAIM_HISTORY.insert_time, 101) AS CLAIMANT_REOPENED_DT,
						@source_key,
						policy.policy_system
					FROM AW_SRC.ebao.claim_T_CLM_CASE AS CLAIM
					LEFT JOIN AW_SRC.ebao.claim_T_CLM_OBJECT AS SUBCLAIM
						ON SUBCLAIM.CASE_ID = CLAIM.CASE_ID
						AND SUBCLAIM.region_source = CLAIM.region_source
					LEFT JOIN AW_SRC.ebao.claim_T_CLM_POLICY AS POLICY
					ON POLICY.CASE_ID = CLAIM.CASE_ID	
					AND POLICY.region_source = CLAIM.region_source
					LEFT JOIN (SELECT ROW_NUMBER()OVER(PARTITION BY [ADDRESS_LOOKUP].[region_source],[ADDRESS_LOOKUP].[source_id] ORDER BY [ADDRESS_LOOKUP].[update_time] desc)AS rn,* FROM  AW_SRC.ebao.claim_t_int_address AS ADDRESS_LOOKUP WHERE [ADDRESS_LOOKUP].[address_page_type] IN ( 'REGISTRATION_PAGE','FNOL_PAGE')
					)AS ADDRESS_LOOKUP
					ON ADDRESS_LOOKUP.SOURCE_ID = SUBCLAIM.CASE_ID
					AND ADDRESS_LOOKUP.region_source = SUBCLAIM.region_source
					AND [ADDRESS_LOOKUP].[rn] = 1 
					LEFT JOIN AW_SRC.ebao.address_t_pub_address AS ADDRESS
					ON ADDRESS.ADDRESS_ID = ADDRESS_LOOKUP.T_ADDRESS_ID  
					AND ADDRESS.region_source = ADDRESS_LOOKUP.region_source
					LEFT JOIN (SELECT his.OBJECT_ID, his.NEW_STATUS,his.insert_time,his.region_source,ROW_NUMBER() OVER(PARTITION BY his.region_source,his.object_id ORDER BY his.insert_time DESC) AS rn,his.update_time FROM AW_SRC.ebao.claim_T_CLM_OBJECT_HIS his
						       WHERE his.OLD_STATUS IN ('CLOSED', '3') AND his.NEW_STATUS IN ('REOPEN', '5')
						      ) AS SUBCLAIM_HISTORY
					ON SUBCLAIM_HISTORY.OBJECT_ID = SUBCLAIM.OBJECT_ID
					AND SUBCLAIM_HISTORY.region_source = SUBCLAIM.region_source
					AND SUBCLAIM_HISTORY.rn=1
					LEFT JOIN (SELECT his.OBJECT_ID, his.NEW_STATUS,his.insert_time,his.region_source,ROW_NUMBER() OVER(PARTITION BY his.region_source,his.object_id ORDER BY his.insert_time DESC) AS rn,his.update_time FROM AW_SRC.ebao.claim_T_CLM_OBJECT_HIS his
								WHERE his.NEW_STATUS IN ('CLOSED', '3')
								) AS SUBCLAIM_HISTORY2
					ON SUBCLAIM_HISTORY2.OBJECT_ID = SUBCLAIM.OBJECT_ID
					AND SUBCLAIM_HISTORY2.region_source = subclaim.region_source
					AND SUBCLAIM_HISTORY2.rn=1		
					LEFT JOIN DM_DataStandard.eBao.CountryMap AS cm
						 ON cm.CountryCode =ADDRESS.COUNTRY 
					LEFT JOIN (SELECT    d.REFER_ID,MIN(d.DUE_DATE) AS DUE_DATE,MAX(d.update_time) AS update_time,d.region_source FROM AW_SRC.ebao.DIARY_T_PUB_DIARY d WHERE d.ATTACH_TO = 'Claim' AND d.status = 1 GROUP BY d.REFER_ID,d.region_source) diaryclaim
					  ON subclaim.CASE_ID = diaryclaim.REFER_ID				 
					  AND SUBCLAIM.region_source = diaryclaim.region_source
					LEFT JOIN (SELECT    d.REFER_ID,MIN(d.DUE_DATE) AS DUE_DATE,d.attach_to,MAX(d.update_time)AS update_time,d.region_source FROM AW_SRC.ebao.DIARY_T_PUB_DIARY d  WHERE d.ATTACH_TO LIKE 'Subclaim%' AND d.status = 1 GROUP BY d.REFER_ID,d.attach_to,d.region_source) diarysubclaim
					  ON subclaim.CASE_ID = diarysubclaim.REFER_ID
					  AND SUBCLAIM.region_source = diarysubclaim.region_source
					AND diarysubclaim.ATTACH_TO  =  'Subclaim ' + subclaim.SEQ_NO
					LEFT JOIN AW_SRC.ebao.pub_t_pub_user AS usr ON SUBCLAIM.OWNER_ID = usr.user_id AND SUBCLAIM.region_source = usr.region_source
					LEFT JOIN AW_SRC.ebao.pub_t_pub_branch AS br ON usr.org_id = br.party_id AND SUBCLAIM.region_source = br.region_source
					LEFT JOIN DM_DataStandard.eBao.BranchMap AS dbr ON dbr.BranchCode = br.party_code
					LEFT JOIN (SELECT ROW_NUMBER()OVER(PARTITION BY CTPA.region_source,CTPA.object_id ORDER BY CTPA.insert_time ASC,CTPA.audit_time ASC) rn_origbr,CTPA.audit_id,CTPA.object_id,CTPA.org_id,CTPA.region_source FROM aw_src.ebao.claim_t_pub_audit AS CTPA )AS aud 
						ON aud.object_id = SUBCLAIM.object_id
						AND aud.region_source = SUBCLAIm.region_source
						AND aud.rn_origbr = 1
					LEFT JOIN AW_SRC.ebao.pub_t_pub_branch AS origbr ON aud.org_id = origbr.party_id AND aud.region_source = origbr.region_source
					LEFT JOIN DM_DataStandard.eBao.BranchMap AS dborigbr ON dborigbr.BranchCode = origbr.party_code
					LEFT JOIN (SELECT CTCO.region_source,CTCO.object_id,MAX(RESERVE_HISTORY.update_time) AS res_date,MAX(SETTLE_ITEM.update_time) AS pmt_date
								FROM
								AW_SRC.ebao.claim_t_clm_item  AS CTCO 
								LEFT JOIN  AW_SRC.ebao.claim_T_CLM_RESERVE AS RESERVE ON CTCO.item_id = RESERVE.item_id AND CTCO.region_source = RESERVE.region_source AND RESERVE.lock_flag = 'N'
								LEFT JOIN AW_SRC.ebao.claim_T_CLM_RESERVE_HIS AS RESERVE_HISTORY ON RESERVE_HISTORY.ITEM_ID = RESERVE.ITEM_ID AND RESERVE_HISTORY.RESERVE_TYPE = RESERVE.RESERVE_TYPE AND RESERVE_HISTORY.region_source = RESERVE.region_source
								LEFT JOIN AW_SRC.ebao.claim_T_CLM_SETTLE_ITEM AS SETTLE_ITEM ON SETTLE_ITEM.item_id = CTCO.item_id AND SETTLE_ITEM.payment_type  IS NOT NULL AND SETTLE_ITEM.settlement_item_no IS NOT NULL AND SETTLE_ITEM.region_source = CTCO.region_source
								GROUP BY CTCO.object_id,CTCO.region_source
							   )AS movements ON movements.object_id = SUBCLAIM.object_id  AND movements.region_source = SUBCLAIM.region_source
					LEFT JOIN (SELECT CTCP.party_id,CTCP.case_id,CTCP.update_time,CTCP.region_source,ROW_NUMBER() OVER(PARTITION BY CTCP.region_source,CTCP.case_id ORDER BY CTCP.update_time DESC) AS party_latest FROM AW_SRC.ebao.claim_t_clm_party AS CTCP ) AS party ON party.case_id = CLAIM.case_id AND party.party_latest = 1 AND party.region_source = CLAIM.region_source
					LEFT JOIN (SELECT note_id,case_id,update_time,note_level,region_source,ROW_NUMBER() OVER(PARTITION BY region_source,case_id ORDER BY update_time desc) AS nrn FROM AW_SRC.[ebao].[claim_t_clm_note] WHERE note_level = 'claim') AS note ON note.case_id = CLAIM.case_id AND note.nrn =1 AND note.REGION_SOURCE = CLAIM.region_source
					LEFT JOIN (SELECT note_id,case_id,update_time,note_level,region_source,ROW_NUMBER() OVER(PARTITION BY case_id,note_level ORDER BY update_time desc) AS snrn FROM AW_SRC.[ebao].[claim_t_clm_note] WHERE note_level <> 'claim') AS subclaimnote oN subclaimnote.case_id = claim.case_id AND subclaimnote.snrn =1 AND  subclaimnote.note_level = SUBCLAIM.object_id AND subclaimnote.REGION_SOURCE = SUBCLAIM.region_source
					LEFT JOIN (SELECT intance_id,update_time,case_id,region_source,ROW_NUMBER() OVER(PARTITION BY region_source,case_id ORDER BY update_time desc) AS trn FROM AW_SRC.[ebao].[claim_t_clm_task_his]) AS task ON task.case_id = CLAIM.case_id AND task.region_source = CLAIM.region_source AND task.trn=1 
					LEFT JOIN AW_SRC.Premium_hongkong.xmm016 lob ON lob.class = SUBCLAIM.business_class
					LEFT JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED ON INSURED.insured_id = SUBCLAIM.insured_id AND Insured.region_source = SUBCLAIM.region_source
					LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
                               FROM AW_SRC.premium_singapore.uwm120 AS u
                               WHERE ISNULL(u.deleted_flag ,0) = 0
			                  )tsg
							ON POLICY.aw_policy_id = tsg.policy+'_'+CAST(tsg.rencnt AS VARCHAR(3))
							AND SUBCLAIM.business_class = tsg.class 
							AND TRY_CAST(INSURED.insured_name AS INT) = tsg.riskgp 
							AND TRY_CONVERT(INT, SUBCLAIM.insured_id_one) = tsg.riskno
							AND tsg.latest_endcnt =1
							AND CLAIM.region_source = 1
					LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
                               FROM AW_SRC.premium_australia.uwm120 AS u
			                  )tau
							ON POLICY.aw_policy_id = tau.policy+'_'+CAST(tau.rencnt AS VARCHAR(3))
							AND SUBCLAIM.business_class = tau.class AND TRY_CAST(INSURED.insured_name AS INT) = tau.riskgp AND TRY_CONVERT(INT, SUBCLAIM.insured_id_one) = tau.riskno
							AND tau.latest_endcnt =1
							AND CLAIM.region_source = 3
					LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
                               FROM AW_SRC.premium_labuan.uwm120 AS u
                               WHERE ISNULL(u.deleted_flag ,0) = 0
			                  )tlb
							ON POLICY.aw_policy_id = tlb.policy+'_'+CAST(tlb.rencnt AS VARCHAR(3))
							AND SUBCLAIM.business_class = tlb.class AND TRY_CAST(INSURED.insured_name AS INT) = tlb.riskgp AND TRY_CONVERT(INT, SUBCLAIM.insured_id_one) = tlb.riskno
							AND tlb.latest_endcnt =1
							AND CLAIM.region_source = 1 AND POLICY.organ_id ='370000004'
					-- Genius
					LEFT JOIN 
					(
					SELECT 
						LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE)) policycode,
						RTRIM(CASE WHEN sec.SKSXCD <> '*BK' THEN sec.SKMANU + sec.SKMASE + sec.SKRKRS+ sec.SKSXCD
											ELSE sec.SKMANU + sec.SKMASE + sec.SKRKRS
										END) AS sectioncode,
						RTRIM(CASE WHEN sec.SKSXCD <> '*BK' THEN secd.SFMANU + secd.SFMASE + secd.SFRKRS + sec.SKSXCD + secd.SFSDSQ
							ELSE secd.SFMANU + secd.SFMASE + secd.SFRKRS + secd.SFSDSQ END) AS SectionDetailCode,
						zuma.MADPCD  AS [Department code],
						zuma.MAMABN AS  [Branch Name Code], 
						zuma.MAPORF AS [Master Reference],
						zuma.MAMAPC AS [Master Product Code],
						sec.SKRKRS AS [Section Sequence],
						sec.SKSEPD AS [Section Product Code],
						secd.SFPRCO AS [Section Deatil Product Code],
						secd.SFSDSQ AS [Section Detail Sequence],
						secd.SFSFTL AS [Section Detail Title],
						SECD.SFC2CD AS [Section LOB],
						ASSRD_CD,
						LOSS_BRKR_CD,
						GMEndorse.ern
					FROM 
					SRC_GENIUS_DB.dbo.ZUMADF00_Master AS zuma
					LEFT OUTER JOIN src_genius_db.dbo.ZUSKDF00_Section AS sec 
						ON zuma.MAMANU = sec.SKMANU 
						AND zuma.MAMASE = sec.SKMASE

					LEFT OUTER JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail AS secd
						ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS
					LEFT OUTER JOIN
					(			
						Select * From
						(
						SELECT 
						MEMANU,
						MEMASE,
						MEEDNO,
						LTRIM(RTRIM(MEMANU)) + LTRIM(RTRIM(MEMASE)) policycode,
						MEPNSN AS ASSRD_CD, 
						MEBRNC AS LOSS_BRKR_CD,
						row_number() Over (Partition By LTRIM(RTRIM(MEMANU)) + LTRIM(RTRIM(MEMASE)) Order By MEEDNO Desc) ern
						FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
						) Endorse Where ern = 1
					)GMEndorse on GMEndorse.policycode = LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE))
					WHERE 
					zuma.MAMABN IN ('SINGAST','SNGLYD','SNGPOR','HNGKNG','HNGKAST','LABUAN','BRISBANE','AUSTRAL','MELBOURN','LLYSING') 
					) GMast
							ON POLICY.aw_policy_id = GMast.[Master Reference] 
							AND SUBCLAIM.business_class = GMast.[Section LOB]
							AND TRY_CAST(INSURED.insured_name AS INT) = GMast.[Section Detail Sequence]
							--AND TRY_CONVERT(INT, SUBCLAIM.insured_id_one) = GMast.[Section Detail Sequence]
							AND GMast.ern = 1
					Left Join EDW_Staging.dbo._USBranchMappings bm ON bm.Branch = GMast.[Branch Name Code]
							
					WHERE 	 
					SUBCLAIM.STATUS_CODE IS NOT NULL
					AND UPPER(SUBCLAIM.STATUS_CODE) IN ('5','6','CLOSED','OPEN','REOPEN')
					AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')
					AND CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401' --EXCLUDE 'GENERIC PRODUCT' (PRODUCT_TYPE_CODE = 'GNRC')
					AND CLAIM.LOSS_CAUSE <> 'COL_GNRC_01'
					AND  (CAST(CLAIM.UPDATE_TIME AS DATETIME2)  >= @stagingdate
					     OR
						 CAST(SUBCLAIM.UPDATE_TIME AS DATETIME2) >= @stagingdate
						)
					;

/******'Do Premium Related Updates'****/
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.Claim (NOLOCK) WHERE region_source = '01' AND HNDL_BRANCH_CD ='SINGAST' and policy_system = 'Premium')
 BEGIN
	--update SG - ASSRD_CD
		UPDATE c
		SET  c.ASSRD_CD = 'PSG'+ t.insref+ '_' + t.name1
		FROM
		EDW_Staging.eBao.claim c
		LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,RTRIM(LTRIM(u.insref)) AS insref,u.name1,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt ORDER BY u.endcnt DESC) AS latest_endcnt  
					FROM AW_SRC.premium_singapore.uwm100 AS u
					WHERE isnull(u.deleted_flag ,0) = 0
					)t
					ON SUBSTRING(c.MSTR_PLCY_CD,0,
                    CHARINDEX('_', c.MSTR_PLCY_CD, CHARINDEX('_', c.MSTR_PLCY_CD) + 1)
                ) = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
					AND t.latest_endcnt =1
		  WHERE c.region_source  = '01' 
		  AND c.HNDL_BRANCH_CD ='SINGAST' and policy_system = 'Premium';
END
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.Claim (NOLOCK) WHERE region_source = '01' AND HNDL_BRANCH_CD ='LABUAN' and policy_system = 'Premium')
 BEGIN
		--update LB - ASSRD_CD
		UPDATE c
		SET  c.ASSRD_CD = 'PLB'+ t.insref+ '_' + t.name1
		FROM
		EDW_Staging.eBao.claim c
		LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,RTRIM(LTRIM(u.insref)) AS insref,u.name1,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt ORDER BY u.endcnt DESC) AS latest_endcnt  
					FROM AW_SRC.premium_labuan.uwm100 AS u
					WHERE isnull(u.deleted_flag ,0) = 0
					)t
					ON SUBSTRING(c.MSTR_PLCY_CD,0,
                    CHARINDEX('_', c.MSTR_PLCY_CD, CHARINDEX('_', c.MSTR_PLCY_CD) + 1)
                ) = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
					AND t.latest_endcnt =1
		  WHERE c.region_source  = '01'
		  AND c.HNDL_BRANCH_CD = 'LABUAN' and policy_system = 'Premium';
 END
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.Claim WHERE region_source = '02' and policy_system = 'Premium')
 BEGIN
	UPDATE c
	SET  c.ASSRD_CD = 'PHK'+ t.insref+ '_' + t.name1
	FROM
	EDW_Staging.eBao.claim c
	LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,RTRIM(LTRIM(u.insref)) AS insref,u.name1,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt ORDER BY u.endcnt DESC) AS latest_endcnt  
			FROM AW_SRC.premium_hongkong.uwm100_delta AS u
			WHERE u.archived = 0
			)t
			ON SUBSTRING(c.MSTR_PLCY_CD,0,
                    CHARINDEX('_', c.MSTR_PLCY_CD, CHARINDEX('_', c.MSTR_PLCY_CD) + 1)
                )= t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
			AND t.latest_endcnt =1
	WHERE c.region_source  = '02' and policy_system = 'Premium' ;
 END
 IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.Claim (NOLOCK) WHERE region_source = '03' and policy_system = 'Premium')
 BEGIN
	--update AU - ASSRD_CD
		UPDATE c
		SET  c.ASSRD_CD = 'PAU'+ t.insref+ '_' + t.name1
		FROM
		EDW_Staging.eBao.claim c
		LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,RTRIM(LTRIM(u.insref)) AS insref,u.name1,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt ORDER BY u.endcnt DESC) AS latest_endcnt  
					FROM AW_SRC.premium_australia.uwm100 AS u
					)t
					ON SUBSTRING(c.MSTR_PLCY_CD,0,
                    CHARINDEX('_', c.MSTR_PLCY_CD, CHARINDEX('_', c.MSTR_PLCY_CD) + 1)
                ) = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
					AND t.latest_endcnt =1
		  WHERE c.region_source  = '03' and policy_system = 'Premium' ;
 END
     
        SET @vn_rows_processed = ROWCOUNT_BIG();

				
		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
