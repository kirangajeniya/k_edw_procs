-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY


-- 2 minutes in dev
--  minutes in uat
--SELECT COUNT(*) FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY  -- 858,235
--SELECT COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY  -- 256,816
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY

--SELECT TOP 10 * FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From

--SELECT TOP 10 Policy_Number FROM sandbox.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY WHERE Policy_Number NOT IN (SELECT Policy_Number FROM EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY)


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY]
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY.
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

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY;

    INSERT INTO EDW_PREPROD.[dbo].[LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY]
               ([PolPeriod]
               ,[Policy_Expiry_Date]
               ,[Policy_Inception_Date]
               ,[Claim_Master_Reference]
               ,[Policy_Number]
               ,[InvolvedDoctor]
               ,[Count_Claim_Master_Reference_]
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
			   ,ClaimType )
    SELECT (CONVERT(varchar, POL.INCEPT__1, 101) + ' to ' + CONVERT(varchar, POL.EXP__1, 101)) AS PolPeriod,
      POL.EXP__1,
      POL.INCEPT__1,
      MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference ,
      POL.PLCY_NBR AS Policy_Number ,

      MAP_CLM.INCIDENT_LOCATION_DESC AS InvolvedDoctor,
      COUNT(MAP_CLM.CLM_MSTR_REF) AS Count_Claim_Master_Reference_, 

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
	  ,ISNULL(MAP_CLM.IVOS_PRODUCT, 'Uncoded') AS ClaimType
    FROM     ( EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
	LEFT OUTER JOIN -- to include all the policies regardles of the claim existence
	( SELECT  BE_ID ,
                        CLM_MSTR_REF ,
                        INCIDENT_LOCATION_DESC,
                        MSTR_PLCY_PARENT,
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
            --  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
              ON MAP_CLM.MSTR_PLCY_PARENT = POL.BE_ID
             )
    LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims
    ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
    --AND RS_Direct_Claims.accounting_period_date <= @vdt_partition_date
    WHERE 1= 1
    AND POL.PLCY_PROD_DEPT_NAME in ('Healthcare PL', 'Program Business')
	AND POL.PLCY_STAT_NAME <> 'Lost Renewal' --06092023
    GROUP BY POL.EXP__1, POL.INCEPT__1, POL.PLCY_NBR, MAP_CLM.CLM_MSTR_REF, MAP_CLM.INCIDENT_LOCATION_DESC, ISNULL(MAP_CLM.IVOS_PRODUCT, 'Uncoded')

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

