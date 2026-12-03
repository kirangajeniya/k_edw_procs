-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL


-- 2 minutes in dev
--  minutes in uat
--SELECT COUNT(*) FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL  -- 858,235
--SELECT COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL  -- 256,816
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL

--SELECT TOP 10 * FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From

--SELECT TOP 10 Policy_Number FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL WHERE Policy_Number NOT IN (SELECT Policy_Number FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL)


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL]
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
  **		2021-10-29	Robert Mc Gonigle  Initial version
  **        2022-05-02  Masha Shtaveman    Added  ALAEPaid,ALAEReserve,ClaimType 
  **		2023-03-09  Masha Shatveman    Outer JOIN from Policy to Claims to include all the policies regardles of the claim existence
	**		2023-06-09  Masha Shatveman		PLCY_STAT_NAME <> 'Lost Renewal' condition added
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

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';
        --SELECT @vdt_partition_date

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL;

    INSERT INTO EDW_PREPROD.[dbo].[LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL]
           ([Policy_Number]
           ,[Policy_Inception_Date]
           ,[Policy_Expiry_Date]
           ,[Risk_Location_State]
           ,[Policy_Assured_Name]
           ,[PolNbr]
           ,[Product]
           ,[Insurer_Name]
           ,[Claimant_Name]
           ,[Claim_Master_Reference]
           ,[Litigated]
           ,[Severity_Code]
           ,[Insurance_Type]
           ,[LawsuitYN]
           ,[LawClmNotice]
           ,[Event_Date]
           ,[Claim_Status_Name]
           ,[Advised_Date]
           ,[Claim_Closed_Date]
           ,[Loss_Area_Code]
           ,[InvolvedDoctor]
           ,[Incident_Description]
           ,[Claimant_Loss_Description]
           ,[Claim_Cause_Group]
           ,[PolPeriod]
           ,[IndemnityPaid]
           ,[IndemnityRSV]
           ,[IndemnityIncurred]
           ,[DefensePaid]
           ,[DefenseReserve]
           ,[DefenseIncurred]
           ,[SummaryPaid]
           ,[SummaryReserve]
           ,[SummaryIncurred]
           ,[DeductiblePaid]
           ,[DeductibleReserve]
           ,[DeductibleIncurred]
           ,[NetPaid]
           ,[NetReserve]
           ,[NetIncurred]
		   ,ALAEPaid
		   ,ALAEReserve
		   ,ClaimType
		   ,Risk_Location_State_TRX)
    SELECT 
      POL.PLCY_NBR AS Policy_Number ,
      POL.INCEPT__1 AS Policy_Inception_Date,
      POL.EXP__1 AS Policy_Expiry_Date,

      pol.RISK_LOC_ST_NAME AS Risk_Location_State,
      pol.ASSRD_NAME AS Policy_Assured_Name,
      SUBSTRING(POL.PLCY_NBR, 1, 9) AS PolNbr,
      POL.PROD_NAME AS Product,
      POL.INSRD_NAME AS Insurer_Name,
      MAP_CLM.CLAIMANT_NAME AS Claimant_Name ,
      MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference ,

      MAP_CLM.LITIGATED AS Litigated,
      MAP_CLM.SEVERITY_CODE AS Severity_Code,
      MAP_CLM.INSURANCE_TYPE_DESC AS Insurance_Type,
      CASE
          WHEN MAP_CLM.LITIGATED = 'Y'
              AND MAP_CLM.INSURANCE_TYPE_DESC = 'Medical' THEN
              'Lawsuit'
          ELSE
              'Claim'
      END AS LawsuitYN,
      CASE
          WHEN LEFT(MAP_CLM.SEVERITY_CODE, 1) IN ( '1', '2', '3', '7' ) THEN
              CASE
                  WHEN MAP_CLM.LITIGATED = 'Y'
                      AND MAP_CLM.INSURANCE_TYPE_DESC = 'Medical' THEN
                      'Lawsuit'
                  ELSE
                      'Claim'
              END
          WHEN LEFT(MAP_CLM.SEVERITY_CODE, 1) IN ( '4', '5', '6', '8' ) THEN
              'Notice'
          ELSE
              ' '
      END AS LawClmNotice,
      MAP_CLM.EVNT_DT AS Event_Date,
      CASE MAP_CLM.CLM_STAT_NAME
          WHEN 'Finalised' THEN
              'Closed'
          ELSE
              'Open'
      END AS Claim_Status_Name,
      MAP_CLM.ADVSD_DT AS Advised_Date,
      MAP_CLM.CLAIM_CLOSED_DATE AS Claim_Closed_Date,
      MAP_CLM.LOSS_AREA_CD AS Loss_Area_Code,
      MAP_CLM.INCIDENT_LOCATION_DESC AS InvolvedDoctor,
      MAP_CLM.INCIDENT_DESC AS Incident_Description,
      MAP_CLM.CLAIMANTLOSSDESCRIPTION AS Claimant_Loss_Description,
      MAP_CLM.CLAIM_CAUSE_GROUP_DESC AS Claim_Cause_Group,


      (CONVERT(varchar, POL.INCEPT__1, 101) + ' to ' + CONVERT(varchar, POL.EXP__1, 101)) AS PolPeriod,


      --COUNT(MAP_CLM.CLM_MSTR_REF) AS Count_Claim_Master_Reference_, 

      CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD)
      END AS IndemnityPaid ,  --C5

      CASE WHEN SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES)
      END AS IndemnityRSV ,  --C6

      CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES)
      END AS IndemnityIncurred  --C7

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD)
      END AS DefensePaid  --C8

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES)
      END AS DefenseReserve  --C9

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES)
      END AS DefenseIncurred  --C10

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD)
      END AS SummaryPaid  --C11

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES)
      END AS SummaryReserve  --C12

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES)
      END AS SummaryIncurred  --C13

      ,CASE WHEN SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD)
      END AS DeductiblePaid  --C14

      ,CASE WHEN SUM(RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES)
      END AS DeductibleReserve  --C15

      ,CASE WHEN SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES)
      END AS DeductibleIncurred  --C16

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD)
      END
      -
      CASE WHEN SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD)
      END
        AS NetPaid  --C17

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES)
      END
      -
      CASE WHEN SUM(RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES)
      END AS NetReserve  --C18

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_IND_PD_USD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.CLM_IND_RES_USD
                    + RS_Direct_Claims.IND_DED_RES
                    + RS_Direct_Claims.CLM_DEF_PD_USD
                    + RS_Direct_Claims.CLM_ALAE_PD_USD
                    + RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.CLM_DEF_RES_USD
                    + RS_Direct_Claims.CLM_ALAE_RES_USD
                    + RS_Direct_Claims.DEF_DED_RES
                    )
      END
      -
      CASE WHEN SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES
                    ) IS NULL
            THEN 0
            ELSE SUM(RS_Direct_Claims.DEF_DED_PD
                    + RS_Direct_Claims.IND_DED_PD
                    + RS_Direct_Claims.DEF_DED_RES
                    + RS_Direct_Claims.IND_DED_RES)
      END AS NetIncurred  --C19

	  ,CASE WHEN SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) IS NULL THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) END AS ALAEPaid  --

      ,CASE WHEN SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) IS NULL THEN 0
            ELSE SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) END AS ALAEReserve  --
    --INTO sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL
	,ISNULL(MAP_CLM.IVOS_PRODUCT, 'Uncoded') AS ClaimType
	,ISNULL(pol_TXN.RISK_LOC_ST_NAME, 'N/A') AS Risk_Location_State_TXN
    FROM     ( EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
				LEFT OUTER JOIN -- to include all the policies regardles of the claim existance
	( SELECT  BE_ID ,
                        CLM_MSTR_REF ,
                        INCIDENT_LOCATION_DESC,
                        CLAIMANT_NAME,
                        MSTR_PLCY_PARENT,
                        LITIGATED,
                        SEVERITY_CODE,
                        INSURANCE_TYPE_DESC,
                        EVNT_DT,
                        CLM_STAT_NAME,
                        ADVSD_DT,
                        CLAIM_CLOSED_DATE,
                        LOSS_AREA_CD,
                        INCIDENT_DESC,
                        CLAIMANTLOSSDESCRIPTION,
                        CLAIM_CAUSE_GROUP_DESC,
						IVOS_PRODUCT
                FROM    EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                WHERE   MAP_CLM.clm_mstr_ref <> '-9999'
                        AND MAP_CLM.CLM_SECT <> '$NOOID'
                        --AND left(MAP_CLM.SEVERITY_CODE, 1) = '4'  -- this excludes too many records
                        AND (MAP_CLM.LITIGATION_TYPE_DESC IS NULL
                            OR MAP_CLM.LITIGATION_TYPE_DESC NOT IN ('Action Involving Darwin Co.', 'Action Involving Insurer'))
                        AND MAP_CLM.CLAIMANT_NAME NOT  like 'DEDUCTIBLE WRITE OFF%'
                        AND MAP_CLM.CLAIMANT_NAME NOT  like '%Direct Action%'
                        AND MAP_CLM.CLAIMANT_NAME NOT  like '%Coverage Action%'
                        AND MAP_CLM.CLAIMANT_NAME NOT  like '%Opened in Error%'
                        AND MAP_CLM.CLAIMANT_NAME NOT  like '%OpenedInError%'
                        AND MAP_CLM.CLAIMANT_NAME <> 'Withdrawn'
              ) MAP_CLM
           --   INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
              ON MAP_CLM.MSTR_PLCY_PARENT = POL.BE_ID
             )
    LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims
    ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
	LEFT OUTER join  EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL_TXN
		on POL_TXN.BE_ID = RS_Direct_Claims.DIRECT_MSTR_PLCY_OID
    --AND RS_Direct_Claims.accounting_period_date <= @vdt_partition_date
    WHERE 1= 1
    --AND MAP_CLM.CLM_MSTR_REF = '2019021847 - 1'
    AND POL.PLCY_PROD_DEPT_NAME in ('Healthcare PL', 'Program Business')
	AND POL.PLCY_STAT_NAME <> 'Lost Renewal' --06092023
    GROUP BY POL.EXP__1, POL.INCEPT__1, POL.PLCY_NBR, pol.RISK_LOC_ST_NAME, pol.ASSRD_NAME,
    POL.PROD_NAME, POL.INSRD_NAME,
    MAP_CLM.CLM_MSTR_REF, MAP_CLM.INCIDENT_LOCATION_DESC, MAP_CLM.CLAIMANT_NAME,
    MAP_CLM.LITIGATED, MAP_CLM.SEVERITY_CODE, MAP_CLM.INSURANCE_TYPE_DESC, MAP_CLM.EVNT_DT, MAP_CLM.CLM_STAT_NAME
    , MAP_CLM.ADVSD_DT, MAP_CLM.CLAIM_CLOSED_DATE, MAP_CLM.LOSS_AREA_CD, MAP_CLM.INCIDENT_DESC, MAP_CLM.CLAIMANTLOSSDESCRIPTION
    , MAP_CLM.CLAIM_CAUSE_GROUP_DESC, ISNULL(MAP_CLM.IVOS_PRODUCT, 'Uncoded')
	,ISNULL(POL_TXN.RISK_LOC_ST_NAME, 'N/A')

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

