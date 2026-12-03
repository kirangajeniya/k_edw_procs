-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_Claim




CREATE PROCEDURE [Websure].[usp_load_Claim]
AS

/*************************************************************************************************
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		13-Jul-2018	Paul Cusack		Changed script to look at the table tblClaim not qryEDW_Claim
**									so that Action Code (ACTN_CD) could be included.
**		26-Nov-2019 Colin Daley		CLMS-1234: Changed mapping for ADVSD_DT.
**      26-FEB-2020 Dinesh P         SD-94615 Catastrophe Codes not updating in EDW From WEBSURE
**      11-May-2020 Jerry Fernandez SD-103294 Created a consolidated view [kalido].[att_lvl_cat]  for cat codes and mapped 
									websure catastrophe code to point to different levels of cat code
**      29-NOV-2022 Sonal Pathak    SD-200062 Fix issue of certain claims with expired review dates not updating
**              2024-02-01      Brent Dej        SD-270955 Include new Scheme 692 (GM Commericial UKC)
**              2025-03-18      Brent Dej        SD-325161 Include mapping for DEN/Denmark LOSS_AREA_CD
**
**************************************************************************************************/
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

		/*
			Certain claims have expired review dates which need updating but are not picked up in the standard delta process
		*/
		IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('tempdb.dbo.#NeedsUpdate') )
					DROP TABLE #NeedsUpdate;

		SELECT DISTINCT TRY_CONVERT(INT, CLM_MSTR_REF) AS ClaimID
		INTO #NeedsUpdate
		FROM EDW_PREPROD.dbo.MAP_CLM_EDW
		WHERE CLAIM_SOURCE = 'WEBSURE'
		AND DATEDIFF(DAY, NEXT_RVW_DT, GETDATE()) >= 1

        BEGIN TRANSACTION; 
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Websure';

        DELETE  Websure.Claim
        WHERE   source_key = @source_key; 

        INSERT  INTO [Websure].[Claim]
						([CLM_CD]
           ,[CLM_NAME]
           ,[CLM_MST_REF]
           ,[MSTR_PLCY_CD]
           ,[CLM_TYPE_CD]
           ,[CLM_STAT_CD]
           ,[LOSS_BRKR_REF1]
           ,[LOSS_BRKR_REF2]
           ,[DT_LOSS_FROM]
           ,[DT_LOSS_TO]
           ,[EVNT_DT]
           ,[ADVSD_DT]
           ,[ATTACH_DT]
           ,[DT_LAST_MVMT]
           ,[DT_LAST_SEEN]
           ,[NEXT_REV_DT]
           ,[DT_LAST_UPDT]
           ,[CLM_CLSD_DT]
           ,[DT_LOSS_QUAL_CD]
           ,[LVL1_CAT_CD]
           ,[LVL2_CAT_CD]
           ,[LVL3_CAT_CD]
           ,[HNDL_BRANCH_CD]
           ,[ORGN_BRANCH_CD]
           ,[SBRGTN_CD]
           ,[DNL_REASON_CD]
           ,[ACTN_CD]
           ,[CLM_HNDLR_CD]
           ,[EMP_CLM_HNDLR_CD]
           ,[INTGRTD_OCC_CD]
           ,[NRTV_GRP_CD]
           ,[CLMT_CD]
           ,[LOSS_BRKR_CD]
           ,[ASSRD_CD]
           ,[USR_LAST_UPDT_CD]
           ,[LOSS_AREA_CD]
           ,[LOSS_CAUSE_CD]
           ,[LOSS_ANLYS2_CD]
           ,[LOSS_ANLYS3_CD]
           ,[LOSS_ANLYS4_CD]
           ,[ADVICE_TYPE_QUALIFIER]
           ,[DIARY_DUE_DT]
           ,[DIARY_FREQ]
           ,[DIARY_EMPLOYEE_NM]
           ,[source_key])
        SELECT  cl.[ClaimID] AS CLM_CD
	, CAST(LTRIM(RTRIM(ISNULL(cl.ExtraInfo4, ''))) AS VARCHAR(200)) AS CLM_NAME
	, cl.[ClaimID] AS CLM_MSTR_REF
	, LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(cl.[CertificateNumber],1,15), ''), '-9999'))) + '/' + CAST(cl.[PolicyID] AS  VARCHAR(10)) AS MSTR_PLCY_CD
	, '1' AS CLM_TYP
	, dps.EDWStatusCode AS CLM_STAT_CD
	, '-9999' AS LOSS_BRKR_REF1
	, '-9999' AS LOSS_BRKR_REF2
	, REPLACE(CONVERT(VARCHAR(10), cl.[LossDate], 111), '/', '-') AS DT_LOSS_FROM
	, REPLACE(CONVERT(VARCHAR(10), cl.[LossDate], 111), '/', '-') AS DT_LOSS_TO
	, REPLACE(CONVERT(VARCHAR(10), cl.[LossDate], 111), '/', '-') AS EVNT_DT
	/*** CLMS-1234: Changed mapping for ADVSD_DT ***/
	, REPLACE(CONVERT(VARCHAR(10), cl.ReportedDate, 111), '/', '-') AS ADVSD_DT
  , REPLACE(CONVERT(VARCHAR(10), cl.ClaimDate, 111), '/', '-') AS ATTACH_DT
	, '' AS DT_LAST_MVMT
	, '' AS DT_LAST_SEEN
	, REPLACE(CONVERT(VARCHAR(10), cl.[DateSettled], 111), '/', '-') AS NEXT_REV_DT
	, '' AS DT_LAST_UPDT	--NOT IN OUR VIEW BUT IN THE ORIGINAL TABLE THEY HAVE DateOfLastAction
  , CASE WHEN cl.ClaimStatus = 'Closed' THEN REPLACE(CONVERT(VARCHAR(10), cl.DateOfLastAction, 111), '/', '-') ELSE NULL END AS CLM_CLSD_DT
	, '-9999' AS DT_LOSS_QUAL_CD
	-- SD-103294 JF 05/05/2020
	, CASE WHEN CAT.[CAT_LEVEL] = 1 THEN CAT.CAT_CD ELSE '-9999'  END AS LVL1_CAT_CD
	, CASE WHEN CAT.[CAT_LEVEL] = 2 THEN CAT.CAT_CD ELSE '-9999' END AS LVL2_CAT_CD
	, CASE WHEN CAT.[CAT_LEVEL] = 3 THEN CAT.CAT_CD ELSE '-9999'END AS LVL3_CAT_CD
	
	--, 'LONDON' AS HNDL_BRANCH_CD  -- old
	--, 'LONDON' AS ORGN_BRANCH_CD  -- old

  , CASE WHEN pol.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
         WHEN pol.DepartmentCode IN ('DUB') THEN 'DUBLIN'
		 ELSE 'LONDON'
    END AS HNDL_BRANCH_CD  -- proposed

  , CASE WHEN pol.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
         WHEN pol.DepartmentCode IN ('DUB') THEN 'DUBLIN'
         ELSE 'LONDON'
    END AS ORGN_BRANCH_CD  -- proposed

	, CASE WHEN cl.ExtraInfo5 IS NULL THEN '-9999' WHEN cl.ExtraInfo5 = 'N' THEN 'SUN' WHEN cl.ExtraInfo5 = 'Y' THEN 'SUY' WHEN cl.ExtraInfo5 = 'UI' THEN 'SUU' ELSE '-9999' END AS SBRGTN_CD
	, '-9999' AS DNL_REASON_CD
	, CASE
		WHEN cl.[ExtraInfo6] IS NULL THEN '-9999'
		ELSE 'CS' + SUBSTRING(cl.[ExtraInfo6], 1, 1)
	  END AS ACTN_CD
	, ISNULL(cl.Handler, '-9999') AS CLM_HNDLR_CD
	, ISNULL(cl.Handler, '-9999') AS EMP_CLM_HNDLR_CD
	, '-9999' AS INTGRTD_OCC_CD
	, '-9999' AS NRTV_GRP_CD
	, '-9999' AS CLMT_CD
	, '-9999' AS LOSS_BRKR_CD
--	, '-9999' AS ASSRD_CD
	, 'WEB' + pol.ClientCode AS ASSRD_CD
	, cl.Handler AS USR_LAST_UPDT_CD
	, CASE WHEN cl.[CountryCode] = 'GBIM' THEN 'IMN' 
			WHEN cl.[CountryCode] = 'GBCI' THEN 'CI' 
			WHEN cl.[CountryCode] = 'DEN' THEN 'DNK' 
			ELSE cl.[CountryCode]
		END AS LOSS_AREA_CD
	, CAST(ISNULL(cl.LossCode, '-9999') AS VARCHAR(10)) AS LOSS_CAUSE_CD
	, '-9999' AS LOSS_ANLYS2_CD
	, '-9999' AS LOSS_ANLYS3_CD
	, '-9999' AS LOSS_ANLYS4_CD
	, '-9999' AS ADVICE_TYPE_QUALIFIER
	, REPLACE(CONVERT(VARCHAR(10), cl.[DateSettled], 111), '/', '-') AS DIARY_DUE_DT
	, '-9999' AS DIARY_FREQ
	, '-9999' AS DIARY_EMPLOYEE_NM 
	, @source_key AS source_key
FROM [AW_STG].[websure].[tblClaim] cl
LEFT JOIN [DM_DataStandard].[websure].[ClaimStatus] dps
	ON cl.[ClaimStatus] = dps.[WebsureStatusCode]
LEFT JOIN [AW_STG].[websure].qryEDW_Policy pol
    ON cl.PolicyID = pol.PolicyCode
LEFT JOIN EDW_Staging.Websure.ClaimCatastropheCode cat
	ON cl.CatastropheCode = cat.CAT_CD
WHERE	cl.[SchemeID] IN (612, 672, 692)  -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
AND (
		(	
			cl.LossDate BETWEEN cl.CoverFrom AND cl.CoverTo
		)  -- new
		OR cl.ClaimID IN (SELECT ClaimID FROM #NeedsUpdate)
	)
AND cl.CoverFrom >= '2017-12-16'


--EDW-2277
--Update next review date and claimant code
UPDATE c
SET CLMT_CD = CASE WHEN ct.ClientCode IS NULL THEN '-9999' ELSE 'WEB' + ct.ClientCode END
--SELECT DISTINCT c.CLM_CD, ct.ClientCode, CLMT_CD = CASE WHEN ct.ClientCode IS NULL THEN '-9999' ELSE 'WEB' + ct.ClientCode END
FROM EDW_Staging.Websure.Claim c
LEFT JOIN [AW_STG].[websure].qryEDW_ClaimTransactions ct
ON c.CLM_CD = ct.ClaimCode
--ORDER BY c.CLM_CD, ct.ClientCode

--create a temporary table for the MAX due date (next review date)
		IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('tempdb.dbo.#NextReviewDates') )
					DROP TABLE #NextReviewDates;

SELECT ParentKey, MAX(DateDue) AS NextReviewDate
INTO #NextReviewDates
FROM [AW_STG].[websure].tblNotes WHERE TableName = 'tblClaim' GROUP BY ParentKey-- AND ParentKey = 1313373 ORDER BY EntryDate DESC

UPDATE c
SET NEXT_REV_DT = NextReviewDate
FROM EDW_Staging.Websure.Claim c
LEFT JOIN #NextReviewDates ct
ON c.CLM_CD = ct.ParentKey



		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].websure.Claim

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


