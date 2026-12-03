-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_LOSS_RUN


--15 minutes in dev for dragon only
-- 22 minutes in dev for everything except premium
-- 15 minutes in uat for everything except premium
--SELECT COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN  -- 1,917,436 dragon only, 6,251,690 all except premium
--SELECT PolicySource, COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN GROUP BY PolicySource ORDER BY PolicySource
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN

CREATE PROCEDURE [dbo].[usp_load_LOOKUP_LOSS_RUN]
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_LOSS_RUN
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_LOSS_RUN.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2021-02-09	Gray Eastaugh	   Initial version
	**									   Built to absorb the abuse put onto Cognos
	**									   for hundreds of loss run reports
	**		2021-04-15	Pavan Modem 	   Updated - Added Bound_Dt 
	**		2021-07-29	Tom Pickrell 	   changed to use LOOKUP_DRAGON_POLICY_DEDUCTIBLE tabe, optimize query for performance
  **		2021-10-14	Robert Mc Gonigle  Updated to include all sources except PREMIUM.
  **		2021-11-02	Robert Mc Gonigle  Updated to include IVOS_PRODUCT field. SD-155307.
  **		2022-05-03  Masha Shatveman		Modified join to LOOKUP_DRAGON_POLICY_DEDUCTIBLE to avoid duplicates. SD-190462
			2022-10-05	Subodh Kulkarni		Filter for deleted status records SD-173952
			2022-10-07	Subodh Kulkarni		Add column Map_claim.Per_Claim_Deductible  SD-210068
			2023-07-03  Subodh Kulkarni		Fix Map_claim.Per_Claim_Deductible data.  instead of SUM aggregation need to use AVG     SD-229422
	******************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF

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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LOSS_RUN;

		IF EXISTS(SELECT * FROM sys.indexes idx JOIN sys.objects obj ON idx.object_id=obj.object_id WHERE idx.name='idxLossRun' AND obj.name='LOOKUP_LOSS_RUN')
		BEGIN
			DROP INDEX LOOKUP_LOSS_RUN.idxLossRun
		END;
		IF EXISTS(SELECT * FROM sys.indexes idx JOIN sys.objects obj ON idx.object_id=obj.object_id WHERE idx.name='idxLossRun2' AND obj.name='LOOKUP_LOSS_RUN')
		BEGIN
			DROP INDEX LOOKUP_LOSS_RUN.idxLossRun2
		END	;


	WITH CTE AS 
	(SELECT AVG([DEDUCTIBLE]) [DEDUCTIBLE], plcy_nbr 
		FROM EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DEDUCTIBLE 
		GROUP BY plcy_nbr)

	INSERT INTO EDW_PREPROD.dbo.LOOKUP_LOSS_RUN
	(
		PolicyNumber,
		DR_PolicyNumber,
		Inception_Date,
		Assured_Legal_Name,
		Insurer_Name,
		LOB ,
		ClaimCode,
		DateLossFrom,
		AdvisedDate,
		AttachmentDate,
		ClaimNumber,
		ClaimName,
		ClaimantName,
		ClaimHandler,
		ClaimStatus,
		AffiliateClaimNumber,
		ClaimantMinorCoverage,
		Gross_Indemnity_Reserve_USD ,
		Gross_Indemnity_Paid_USD ,
		Gross_Salvage_Reserve_USD ,
		Gross_Subro_FGU_Res_USD ,
		Gross_Defense_Reserve__USD ,
		Gross_Defense_Paid__USD ,
		Gross_Salvage_Paid_USD ,
		Gross_ALAE_Paid_USD ,
		Gross_ALAE_Paid_With_Ded_USD,
		Gross_ALAE_Reserve_USD ,
		Gross_Defense_Paid_USD ,
		Gross_Subro_Paid_USD ,
		Gross_Indemnity_Deductible_Recovered_USD,
		Gross_Defense_Deductible_Recovered_USD ,
		Gross_Legal_Paid_USD ,
		Gross_Litigation_Paid_USD 	,
		Expiry_Date ,
		BOUND_DT,
		Production_Segment,
		SIR_DED_Flag,
		SUBDED1,
		SUBDED2,
		SIR_limit_USD,
		Assured_Code,
		Defense_Within_Deductible_Reserve_USD,
		Indemnity_Within_Deductible_Reserve_USD ,
		Defense_Within_Deductible_Paid_USD ,
		Indemnity_Within_Deductible_Paid_USD ,
		Incident_Description ,
    ClaimType ,
    PolicySource,
	PER_CLAIM_DEDUCTIBLE
	)

  --SELECT CLAIM_SOURCE, CLAIMANT_NAME, COUNT(*) FROM EDW_PREPROD.dbo.map_clm_edw GROUP BY CLAIM_SOURCE, CLAIMANT_NAME ORDER BY CLAIM_SOURCE, CLAIMANT_NAME
  --SELECT TOP 1000 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN

		SELECT
			pol.PLCY_NBR AS Policy_Number ,
			att_pol.dr_plcy_nbr,
			pol.INCEPT__1 AS Inception_Date ,
			pol.ASSRD_LEGAL_NM AS Assured_Legal_Name ,
			pol.INSRD_NAME AS Insurer_Name ,
			pol.PLCY_LOB_NAME AS LOB ,
			clm.clm_cd,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN CLM.CLAIM_MADE_DATE ELSE clm.DT_LOSS_FROM END  AS Date_Of_Loss_From,
			clm.ADVSD_DT  AS AdvisedDate,
			clm.attch_dt  AS AttachmentDate,
			clm.clm_mstr_ref AS Claimnumber,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN clm.LOSS_CAUSE_NAME ELSE clm.CLM_NAME END AS ClaimName,
			clm.CLAIMANT_NAME AS Claimant_Name,
			clm.CLM_HNDLR_NAME AS Claim_Handler_Name,
			clm.CLM_STAT_NAME AS Claim_Status_Name,
			clm.AFFILIATE_CLAIM_NUMBER AS Affiliate_Claim_Number,
			clm.Claimant_Minor_Coverage AS 	ClaimantMinorCoverage,
			SUM(CLM_IND_RES_USD + IND_DED_RES) AS Gross_Indemnity_Reserve_USD,
			SUM(CLM_IND_PD_USD + IND_DED_PD) AS Gross_Indemnity_Paid_USD ,
			SUM(CLM_SAL_RES_USD) AS Gross_Salvage_Reserve_USD ,
			SUM(CLM_SUB_RES_FGU_USD) AS Gross_Subro_FGU_Res_USD ,
			SUM(CLM_DEF_RES_USD  + DEF_DED_RES)  AS Gross_Defense_Reserve__USD ,
			SUM(CLM_DEF_PD_USD + DEF_DED_PD) AS Gross_Defense_Paid__USD ,
			SUM(CLM_SAL_PD_USD) AS Gross_Salvage_Paid_USD_ ,
			SUM(CLM_ALAE_PD_USD ) AS Gross_ALAE_Paid_USD,
			SUM(CLM_ALAE_PD_USD + DEF_DED_PD) AS Gross_ALAE_Paid_With_Ded_USD,
			SUM(CLM_ALAE_RES_USD) AS Gross_ALAE_Reserve_USD,
			SUM(clm_def_pd_usd + DEF_DED_PD) AS Gross_Defense_Paid_USD,     -- added DEF_DED_PD - Pavan
			SUM(clm_sub_pd_usd) AS Gross_Subro_Paid_USD ,	--New
	--	Premium_USD MONEY,	--New
			SUM(ind_ded_recovered) AS Gross_Indemnity_Deductible_Recovered_USD,	--New
			SUM(def_ded_recovered) AS 	Gross_Defense_Deductible_Recovered_USD ,	--New
	--	LossRatio MONEY,	--New
			SUM(clm_leg_pd_usd) AS Gross_Legal_Paid_USD ,	--New
			SUM(clm_lit_pd_usd) AS Gross_Litigation_Paid_USD, 	--New
	--  New fields from Russell and Mo to add to Loss Run report inclusion
			pol.EXP__1 AS ExpiryDate,
			pol.BOUND_DT AS BOUND_DT,   -- Added bouncd Date
			att_pol.SUBPRODUCTIONSEGMENTDESC AS Production_Segment,
			att_pol.SIR_DEDUCTIBLE_GUARANTEEDCOST,
			att_pol.SUBDED1,
			att_pol.SUBDED2,
			AVG(st.[DEDUCTIBLE]) AS SIR_limit_USD,  --  Added for Deductible 
			pol.assrd_cd AS Assured_Code,
			SUM(DEF_DED_RES) AS Defense_Within_Deductible_Reserve_USD,
			SUM(IND_DED_RES) AS Indemnity_Within_Deductible_Reserve_USD,
			SUM(DEF_DED_PD) AS Defense_Within_Deductible_Paid_USD,
			SUM(IND_DED_PD) AS Indemnity_Within_Deductible_Paid_USD,
			clm.INCIDENT_DESC AS Incident_Description,
      ISNULL(clm.IVOS_PRODUCT, 'Uncoded') AS ClaimType,
      pol.POLICY_SOURCE,
	  
	  --SD 229422 : Data fix . Need to use AVG instead of SUM to get cprrect deductible per claim amt
	  AVG(ISNULL(TRY_CONVERT(MONEY,clm.PER_CLAIM_DEDUCTIBLE),0) ) AS PER_CLAIM_DEDUCTIBLE   --New Column Added per SD-210068
		FROM EDW_PREPROD.dbo.map_policy_direct pol
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_pol ON POL.MSTR_PLCY_CD = att_pol.MSTR_PLCY_CD
			LEFT JOIN EDW_PREPROD.WHSUSR.rs_direct_claim rsc ON pol.be_id=rsc.DIRECT_MSTR_PLCY_OID
			LEFT JOIN EDW_PREPROD.dbo.map_clm_edw clm ON rsc.CLM_SECT_OID=clm.BE_ID
			--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DEDUCTIBLE as st	on pol.plcy_nbr = st.plcy_nbr  
			LEFT JOIN CTE st ON  pol.plcy_nbr = st.plcy_nbr 
		WHERE
			--pol.policy_source = 'DRAGON'
      pol.policy_source != 'PREMIUM'
			--AND att_pol.dr_plcy_nbr IS NOT NULL
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Direct Action%'
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Coverage Action%'
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE 'DEDUCTIBLE WRITE OFF%'
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Opened in Error%'
			AND ISNULL(CLM.CLAIMANT_NAME,'') NOT  LIKE '%OpenedInError%'
			AND ISNULL(CLM.CLAIMANT_NAME,'') <> 'Withdrawn'
			AND ISNULL(CLM.LITIGATION_TYPE_DESC,'')  NOT  IN ('Action Involving Darwin Co.', 'Action Involving Insurer')
			AND ISNULL(pol.PLCY_STAT_NAME,'') <> 'Deleted'  --Filter added per SD-173952
		GROUP by
			pol.plcy_nbr,
			att_pol.dr_plcy_nbr,
			pol.INCEPT__1,
			pol.ASSRD_LEGAL_NM ,
			pol.INSRD_NAME,
			pol.PLCY_LOB_NAME,
			clm.clm_cd,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN CLM.CLAIM_MADE_DATE ELSE clm.DT_LOSS_FROM END,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN clm.LOSS_CAUSE_NAME ELSE clm.CLM_NAME END,
			clm.CLAIMANT_NAME,
			clm.CLM_HNDLR_NAME,
			clm.CLM_STAT_NAME,
			clm.AFFILIATE_CLAIM_NUMBER,
			clm.ADVSD_DT ,
			clm.attch_dt 	,
			clm.clm_mstr_ref,
			clm.clm_name,
			clm.Claimant_Minor_Coverage,
			pol.EXP__1,
			pol.BOUND_DT,
			att_pol.SUBPRODUCTIONSEGMENTDESC,
			att_pol.SIR_DEDUCTIBLE_GUARANTEEDCOST,
			att_pol.SUBDED1,
			att_pol.SUBDED2,
			pol.assrd_cd, 
			clm.INCIDENT_DESC,
      clm.IVOS_PRODUCT,
      pol.POLICY_SOURCE
UNION
		SELECT
			pol.PLCY_NBR AS Policy_Number ,
			att_pol.dr_plcy_nbr,
			pol.INCEPT__1 AS Inception_Date ,
			pol.ASSRD_LEGAL_NM AS Assured_Legal_Name ,
			pol.INSRD_NAME AS Insurer_Name ,
			pol.PLCY_LOB_NAME AS LOB ,
			clm.clm_cd,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN CLM.CLAIM_MADE_DATE ELSE clm.DT_LOSS_FROM END  AS Date_Of_Loss_From,
			clm.ADVSD_DT  AS AdvisedDate,
			clm.attch_dt  AS AttachmentDate,
			clm.clm_mstr_ref AS Claimnumber,
			CASE clm.CLAIM_SOURCE WHEN 'iVOS' THEN clm.LOSS_CAUSE_NAME ELSE clm.CLM_NAME END AS ClaimName,
			clm.CLAIMANT_NAME AS Claimant_Name,
			clm.CLM_HNDLR_NAME AS Claim_Handler_Name,
			clm.CLM_STAT_NAME AS Claim_Status_Name,
			clm.AFFILIATE_CLAIM_NUMBER AS Affiliate_Claim_Number,
			clm.Claimant_Minor_Coverage AS 	ClaimantMinorCoverage,
			SUM(CLM_IND_RES_USD + IND_DED_RES) AS Gross_Indemnity_Reserve_USD,
			SUM(CLM_IND_PD_USD + IND_DED_PD) AS Gross_Indemnity_Paid_USD ,
			SUM(CLM_SAL_RES_USD) AS Gross_Salvage_Reserve_USD ,
			SUM(CLM_SUB_RES_FGU_USD) AS Gross_Subro_FGU_Res_USD ,
			SUM(CLM_DEF_RES_USD  + DEF_DED_RES)  AS Gross_Defense_Reserve__USD ,
			SUM(CLM_DEF_PD_USD + DEF_DED_PD) AS Gross_Defense_Paid__USD ,
			SUM(CLM_SAL_PD_USD) AS Gross_Salvage_Paid_USD_ ,
			SUM(CLM_ALAE_PD_USD ) AS Gross_ALAE_Paid_USD,
			SUM(CLM_ALAE_PD_USD + DEF_DED_PD) AS Gross_ALAE_Paid_With_Ded_USD,
			SUM(CLM_ALAE_RES_USD) AS Gross_ALAE_Reserve_USD,
			SUM(clm_def_pd_usd) AS Gross_Defense_Paid_USD,
			SUM(clm_sub_pd_usd) AS Gross_Subro_Paid_USD ,	--New
	--	Premium_USD MONEY,	--New
			SUM(ind_ded_recovered) AS Gross_Indemnity_Deductible_Recovered_USD,	--New
			SUM(def_ded_recovered) AS 	Gross_Defense_Deductible_Recovered_USD ,	--New
	--	LossRatio MONEY,	--New
			SUM(clm_leg_pd_usd) AS Gross_Legal_Paid_USD ,	--New
			SUM(clm_lit_pd_usd) AS Gross_Litigation_Paid_USD, 	--New
	--  New fields from Russell and Mo to add to Loss Run report inclusion
			pol.EXP__1 AS ExpiryDate,
			pol.BOUND_DT AS BOUND_DT,  -- Added bound_DT 
			att_pol.SUBPRODUCTIONSEGMENTDESC AS Production_Segment,
			att_pol.SIR_DEDUCTIBLE_GUARANTEEDCOST,
			att_pol.SUBDED1,
			att_pol.SUBDED2,
			AVG(st.[DEDUCTIBLE]) AS SIR_limit_USD,  --  Added for Deductible 
			pol.assrd_cd AS Assured_Code,
			SUM(DEF_DED_RES) AS Defense_Within_Deductible_Reserve_USD,
			SUM(IND_DED_RES) AS Indemnity_Within_Deductible_Reserve_USD,
			SUM(DEF_DED_PD) AS Defense_Within_Deductible_Paid_USD,
			SUM(IND_DED_PD) AS Indemnity_Within_Deductible_Paid_USD,
			clm.INCIDENT_DESC AS Incident_Description,
      ISNULL(clm.IVOS_PRODUCT, 'Uncoded') AS ClaimType,
      pol.POLICY_SOURCE,

	  --SD 229422 : Data fix . Need to use AVG instead of SUM to get cprrect deductible per claim amt
	  AVG(ISNULL(TRY_CONVERT(MONEY,clm.PER_CLAIM_DEDUCTIBLE),0) ) AS PER_CLAIM_DEDUCTIBLE	 --New Column Added per SD-210068
		FROM
			EDW_PREPROD.dbo.map_clm_edw clm
			INNER JOIN EDW_PREPROD.dbo.map_policy_direct pol ON clm.MSTR_PLCY_PARENT=pol.BE_ID
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_pol ON POL.MSTR_PLCY_CD = att_pol.MSTR_PLCY_CD 
			LEFT JOIN EDW_PREPROD.WHSUSR.rs_direct_claim rsc on clm.be_id=rsc.CLM_SECT_OID
			--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DEDUCTIBLE as st	on pol.plcy_nbr = st.plcy_nbr  
			LEFT JOIN CTE st ON  pol.plcy_nbr = st.plcy_nbr 
		WHERE
			--pol.policy_source = 'DRAGON'
      pol.policy_source != 'PREMIUM'
			--AND att_pol.dr_plcy_nbr IS NOT NULL
			and ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Direct Action%'
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Coverage Action%'
			and ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE 'DEDUCTIBLE WRITE OFF%'
			AND ISNULL(clm.CLAIMANT_NAME,'') NOT  LIKE '%Opened in Error%'
			AND ISNULL(CLM.CLAIMANT_NAME,'') NOT  LIKE '%OpenedInError%'
			AND ISNULL(CLM.CLAIMANT_NAME,'') <> 'Withdrawn'
			and ISNULL(CLM.LITIGATION_TYPE_DESC,'')  NOT  in ('Action Involving Darwin Co.', 'Action Involving Insurer')
            AND rsc.CLM_SECT_OID IS NULL
			AND ISNULL(pol.PLCY_STAT_NAME,'') <> 'Deleted'  --Filter added per SD-173952
		group by
			pol.plcy_nbr,
			att_pol.dr_plcy_nbr,
			pol.INCEPT__1,
			pol.ASSRD_LEGAL_NM ,
			pol.INSRD_NAME,
			pol.PLCY_LOB_NAME,
			clm.clm_cd,
			case clm.CLAIM_SOURCE when 'iVOS' then CLM.CLAIM_MADE_DATE else clm.DT_LOSS_FROM end,
			case clm.CLAIM_SOURCE when 'iVOS' then clm.LOSS_CAUSE_NAME else clm.CLM_NAME end,
			clm.CLAIMANT_NAME,
			clm.CLM_HNDLR_NAME,
			clm.CLM_STAT_NAME,
			clm.AFFILIATE_CLAIM_NUMBER,
			clm.ADVSD_DT ,
			clm.attch_dt 	,
			clm.clm_mstr_ref,
			clm.clm_name,
			clm.Claimant_Minor_Coverage,
			pol.EXP__1,
			pol.BOUND_DT,
			att_pol.SUBPRODUCTIONSEGMENTDESC,
			att_pol.SIR_DEDUCTIBLE_GUARANTEEDCOST,
			att_pol.SUBDED1,
			att_pol.SUBDED2,
			pol.assrd_cd,
			clm.INCIDENT_DESC,
      clm.IVOS_PRODUCT,
      pol.POLICY_SOURCE
	

		IF NOT EXISTS(SELECT * FROM sys.indexes idx JOIN sys.objects obj ON idx.object_id=obj.object_id WHERE idx.name='idxLossRun' AND obj.name='LOOKUP_LOSS_RUN')
		BEGIN
			CREATE INDEX idxLossRun  ON EDW_PREPROD.dbo.LOOKUP_LOSS_RUN 	(DR_PolicyNumber);
		END
		IF NOT EXISTS(SELECT * FROM sys.indexes idx JOIN sys.objects obj ON idx.object_id=obj.object_id WHERE idx.name='idxLossRun2' AND obj.name='LOOKUP_LOSS_RUN')
		BEGIN
			CREATE INDEX idxLossRun2  ON EDW_PREPROD.dbo.LOOKUP_LOSS_RUN 	(PolicyNumber);
		END


		;WITH PremCTE AS
		(
		SELECT
			pol.PLCY_NBR AS PolicyNumber,
			SUM(rsu.PREMIUMUSD) as TotalPremiumUSD
		FROM
			EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSU
			JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
				ON rsu.DIRECT_MSTR_PLCY_OID=pol.BE_ID
		--WHERE pol.policy_source='DRAGON'
    WHERE pol.policy_source != 'PREMIUM'
		GROUP BY pol.PLCY_NBR
		),
		ClaimCTE AS
		(
		SELECT
			PolicyNumber,
			SUM(Gross_Indemnity_Reserve_USD
			+Gross_Salvage_Reserve_USD
			+Gross_Subro_FGU_Res_USD
			+Gross_Defense_Reserve__USD
			+Gross_Indemnity_Paid_USD
			+Gross_Defense_Paid__USD
			+Gross_Salvage_Paid_USD
			+Gross_ALAE_Paid_USD) as TotalClaimUSD
		FROM
			EDW_PREPROD.dbo.LOOKUP_LOSS_RUN
		GROUP BY PolicyNumber
		)


		-- Calculate the premium and loss ratio
		UPDATE
			LKP
		SET
			LKP.PremiumUSD=PremCTE.TotalPremiumUSD,
			LossRatio=case when nullif(PremCTE.TotalPremiumUSD,0) = 0 then 0 else ISNULL(ClaimCTE.TotalClaimUSD,0) / nullif(PremCTE.TotalPremiumUSD,0) end
		FROM
			EDW_PREPROD.dbo.LOOKUP_LOSS_RUN LKP
				JOIN PremCTE ON PremCTE.PolicyNumber = LKP.PolicyNumber
				JOIN ClaimCTE ON ClaimCTE.PolicyNumber = LKP.PolicyNumber
		WHERE
			1=1

		/*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)

        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id

        COMMIT TRANSACTION

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id

		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH

