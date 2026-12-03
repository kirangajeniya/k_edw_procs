-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROFITABILITY_CLAIMS_DETAIL


-- 2 minutes in dev
--  minutes in uat
--SELECT COUNT(*) FROM sandbox.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL  -- 858,235
--SELECT COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL  -- 856,597
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL

--SELECT TOP 10 * FROM sandbox.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL WHERE Policy_Number = 'C004108/011' ORDER BY Date_Of_Loss_From

--SELECT TOP 10 Policy_Number FROM sandbox.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL WHERE Policy_Number NOT IN (SELECT Policy_Number FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL)
/*
--633 diffs
SELECT san.Policy_Number, san.Policy_LOB, lkp.Policy_LOB
FROM sandbox.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL san
JOIN EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL lkp
ON san.Policy_Number = lkp.Policy_Number
AND san.Claim_Master_Reference = lkp.Claim_Master_Reference
WHERE san.Policy_LOB != lkp.Policy_LOB

--30 diffs
SELECT san.Policy_Number, san.Policy_Product_Department_Name, lkp.Policy_Product_Department_Name
FROM sandbox.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL san
JOIN EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL lkp
ON san.Policy_Number = lkp.Policy_Number
AND san.Claim_Master_Reference = lkp.Claim_Master_Reference
WHERE san.Policy_Product_Department_Name != lkp.Policy_Product_Department_Name
*/


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_PROFITABILITY_CLAIMS_DETAIL]
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROFITABILITY_CLAIMS_DETAIL
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
  **		2021-10-28	Robert Mc Gonigle  Initial version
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

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROFITABILITY_CLAIMS_DETAIL;

INSERT INTO EDW_PREPROD.[dbo].[LOOKUP_PROFITABILITY_CLAIMS_DETAIL]
           ([Policy_Number]
           ,[Claim_Master_Reference]
           ,[Action_Code]
           ,[Claim_Handler_Name]
           ,[Gross_Loss___ALAE_Incurred__USD_]
           ,[Gross_Loss___ALAE_Paid__USD_]
           ,[Claim_Name]
           ,[Claim_Title_Extension]
           ,[Date_Of_Loss_From]
           ,[Policy_Product_Department_Name]
           ,[Policy_LOB]
           ,[Catastrophe_Name]
           ,[Advised_Date]
           ,[Claim_Status_Name]
           ,[Event_Date]
           ,[Count_Claim_Master_Reference_]
           ,[Assured])        
        SELECT  
                                POL.PLCY_NBR AS Policy_Number ,
                                MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference ,

                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN '9' THEN '-9999'
                                  ELSE RIGHT(MAP_CLM.ACTN_CD, 1)
                                END AS Action_Code ,

                                MAP_CLM.CLM_HNDLR_NAME AS Claim_Handler_Name ,

                                CASE WHEN SUM(RS_Direct_Claims.CLM_PD_USD
                                              + RS_Direct_Claims.CLM_RES_USD) IS NULL
                                     THEN 0
                                     ELSE SUM(RS_Direct_Claims.CLM_PD_USD
                                              + RS_Direct_Claims.CLM_RES_USD)
                                END AS Gross_Loss___ALAE_Incurred__USD_ ,

                                CASE WHEN SUM(RS_Direct_Claims.CLM_PD_USD) IS NULL
                                     THEN 0
                                     ELSE SUM(RS_Direct_Claims.CLM_PD_USD)
                                END AS Gross_Loss___ALAE_Paid__USD_ ,

                                MAP_CLM.CLM_NAME AS Claim_Name ,
                                CAST(LCN.Note AS varchar(255)) AS Claim_Title_Extension ,
                                MAP_CLM.DT_LOSS_FROM AS Date_Of_Loss_From ,

                                POL.PLCY_PROD_DEPT_NAME AS Policy_Product_Department_Name ,
                                LOOKUP_PRODUCT_DEPT_LOB_PLCY.LOB AS Policy_LOB ,

                                MAP_CLM.Catastrophe_Name AS Catastrophe_Name ,
                                MAP_CLM.ADVSD_DT AS Advised_Date ,
                                MAP_CLM.Claim_Status_Name ,
                                MAP_CLM.EVNT_DT AS Event_Date ,

                               MIN(MAP_CLM.CLM_MSTR_REF) AS Count_Claim_Master_Reference_, 
                                pol.ASSRD_LEGAL_NM AS Assured
                       FROM     ( ( SELECT  BE_ID ,
                                            CLM_MSTR_REF ,
                                            ACTN_CD ,
                                            CLM_HNDLR_NAME ,
                                            CLM_NAME ,
                                            DT_LOSS_FROM ,
                                            replace(((LVL1_CAT_NAME + LVL2_CAT_NAME) + LVL3_CAT_NAME), 'Uncoded', '') AS Catastrophe_Name , 
                                            ADVSD_DT ,
                                            EVNT_DT ,

                                            CASE 
                                            WHEN 
                                                CLM_STAT_NAME IN ( 
                                                    'Closed', 
                                                    'Finalised' )
                                                THEN
                                                    'Closed'
                                            ELSE 'Active'
                                            END AS Claim_Status_Name, 
                                            MSTR_PLCY_PARENT
                                    FROM    EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                                    WHERE   MAP_CLM.clm_mstr_ref <> '-9999'
                                            AND MAP_CLM.CLM_SECT <> '$NOOID'
                                  ) MAP_CLM
                                  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
									ON MAP_CLM.MSTR_PLCY_PARENT = POL.BE_ID
                                )
                                LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims
									ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
                  AND RS_Direct_Claims.accounting_period_date <= @vdt_partition_date

                 LEFT JOIN (SELECT CLM_SECT_OID, Code, Note FROM EDW_PREPROD.dbo.LOOKUP_CLAIM_NOTES WHERE Code = '0000') LCN
                 ON MAP_CLM.BE_ID = LCN.CLM_SECT_OID

                 LEFT OUTER JOIN EDW_PREPROD.dbo.VW_PRODUCT_DEPT_LOB LOOKUP_PRODUCT_DEPT_LOB_PLCY
                 ON LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Group Code] = POL.PLCY_PROD_GRP_CD 
                 AND LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Code] = POL.PLCY_PROD_DEPT_CD
                 AND LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code] = POL.PLCY_LOB_CD

                  WHERE 1= 1

                  --AND POL.PLCY_NBR = 'C009658/001'
                  --AND POL.PLCY_NBR = 'Q17027618M'
                  --AND POL.PLCY_NBR = 'Q121046T'

                       GROUP BY POL.PLCY_NBR, pol.PLCY_PROD_DEPT_NAME, LOOKUP_PRODUCT_DEPT_LOB_PLCY.LOB, pol.ASSRD_LEGAL_NM
							, RIGHT(MAP_CLM.ACTN_CD, 1), MAP_CLM.CLM_MSTR_REF, MAP_CLM.CLM_HNDLR_NAME, MAP_CLM.CLM_NAME, MAP_CLM.DT_LOSS_FROM
              , MAP_CLM.Catastrophe_Name, MAP_CLM.ADVSD_DT, MAP_CLM.EVNT_DT, MAP_CLM.Claim_Status_Name
              , LCN.Note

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

