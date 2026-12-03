-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_claim


CREATE PROCEDURE steadfast.usp_load_claim
AS
SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

---Get Policy attributes 
IF OBJECT_ID('TEMPDB.DBO.#policy') IS NOT NULL
    DROP TABLE #policy;

SELECT DISTINCT x.PolicyCode,
       x.policyLocator,
       x.Company_brokerCode,
       x.Company_AssuredCode
INTO   #policy
  FROM (   SELECT      p.policyDisplayId AS PolicyCode,
                       p.policyLocator AS policyLocator,
                       pc.broker_account AS Company_brokerCode,
                       p.policyHolderLocator AS Company_AssuredCode,
                       ROW_NUMBER() OVER (PARTITION BY pc.policyLocator
                                              ORDER BY pc.updatedTimestamp DESC,
                                                       pc.endTimestamp DESC) AS is_latest
             FROM      AW_SRC.socotra.policies p
             LEFT JOIN AW_SRC.socotra.policyCharacteristics pc
               ON pc.policyLocator = p.policyLocator
            WHERE      EXISTS (   SELECT 1
                                    FROM AW_SRC.socotra.claims AS C
                                   WHERE C.PolicyLocator = p.policyLocator)) x
 WHERE x.is_latest = 1;

   ---Lats updated user 
   IF EXISTS (   SELECT 1
                FROM tempdb.dbo.sysobjects
               WHERE id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
    DROP TABLE #CLMENTRY;

SELECT *
INTO   #CLMENTRY
  FROM (   SELECT      C.claimLocator,
                       S.txn_CreatorName AS userid,
                       ROW_NUMBER() OVER (PARTITION BY C.ClaimNumber ORDER BY S.updatedTimestamp DESC) AS RNK
             FROM      AW_SRC.socotra.claims AS C
            INNER JOIN AW_SRC.socotra.subclaims AS S
               ON S.claimLocator = C.claimLocator) A
 WHERE A.RNK = 1;


 /*----claim closed dates----*/
    IF OBJECT_ID('TEMPDB.DBO.#CLM_closed') IS NOT NULL
    DROP TABLE #CLM_closed;

	SELECT DISTINCT ADDD._Claim_Number_ AS ClaimNumber,convert(DATETIME,ADDD._Transaction_Created_Date_, 103) AS closedat
	INTO #CLM_closed
	FROM aw_SRC.socotra.aw_data_dump_daily AS ADDD
	WHERE ADDD._Transaction_Type_ = 'Settled Claim';

	INSERT INTO #CLM_closed 
	SELECT c.ClaimNumber ,MAX(r.changeTimestamp) AS closedat
	FROM  AW_SRC.socotra.subclaimreserves AS r
	INNER JOIN AW_SRC.socotra.subclaims AS S 
	  ON S.subclaimLocator = r.subclaimLocator
	INNER JOIN AW_SRC.socotra.claims AS C
	  ON c.claimLocator= s.claimLocator
	WHERE r.changeType = 'reserve.closed'
	AND c.ClaimStatus = 'closed'
	AND NOT EXISTS (SELECT 1 FROM #CLM_closed AS CC WHERE cc.ClaimNumber = c.ClaimNumber)
	GROUP BY c.ClaimNumber;

		
    BEGIN TRANSACTION;

	  DECLARE @source_key TINYINT;

    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'STEADFAST';

    TRUNCATE TABLE steadfast.claim;

    INSERT INTO steadfast.claim (CLM_CD,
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
                       LOSS_CAUSE_CD,
                       LOSS_ANLYS2_CD,
                       LOSS_ANLYS3_CD,
                       LOSS_ANLYS4_CD,
                       ADVICE_TYPE_QUALIFIER,
                       DIARY_DUE_DT,
                       DIARY_FREQ,
                       DIARY_EMPLOYEE_NM,
                       source_key) 
        SELECT DISTINCT 
            c.ClaimNumber, -- CLM_CD - varchar(200)
            c.ClaimNumber+'_'+CAST(UPPER(C.DescriptionofLoss) AS VARCHAR(150)), -- CLM_NAME - varchar(200)
            c.ClaimNumber, -- CLM_MST_REF - varchar(200)
            sp.policyDisplayId, -- MSTR_PLCY_CD - varchar(200)
            '1', -- CLM_TYPE_CD - varchar(50)
            CASE WHEN C.ClaimStatus = 'closed' THEN 4
                     WHEN c.ClaimStatus = 'open' THEN 1
					 WHEN c.ClaimStatus = 'Reopen' THEN 2
					 ELSE 1
					 END, -- CLM_STAT_CD - varchar(50)
            '-9999', -- LOSS_BRKR_REF1 - varchar(200)
            '-9999', -- LOSS_BRKR_REF2 - varchar(200)
            CONVERT (VARCHAR(40),COALESCE(c.LossDate,c.ReportedDate,'01/01/1900'), 101) AS DT_LOSS_FROM ,
            CONVERT (VARCHAR(40),COALESCE(c.LossDate,c.ReportedDate,'01/01/1900'), 101) AS DT_LOSS_TO ,
            CONVERT (VARCHAR(40),COALESCE(c.LossDate,c.ReportedDate,'01/01/1900'), 101)AS EVNT_DT ,
            CONVERT (VARCHAR(40), c.ReportedDate, 101) AS ADVSD_DT ,
            CONVERT (VARCHAR(40), c.RegistrationEntryDate, 101) AS ATTACH_DT ,
            '01/01/1900' AS DT_LAST_MVMT ,
			CONVERT (VARCHAR(40),'01/01/1900', 101) AS DT_LAST_SEEN ,
			CONVERT (VARCHAR(40), '01/01/1900', 101)AS NEXT_REV_DT ,--TBC
            CONVERT (VARCHAR(40), ISNULL(c.LastReviewDate,'01/01/1900'), 101) AS DT_LAST_UPDT ,
            CASE WHEN c.ClaimStatus = 'closed'
                    THEN CONVERT(VARCHAR(40),ISNULL(cc.closedat, c.updatedTimestamp), 101)
                    ELSE '01/01/1900'
            END AS CLM_CLSD_DT ,
            '-9999', -- DT_LOSS_QUAL_CD - varchar(50)
            ISNULL(NULLIF(LEFT(LTRIM(RTRIM(C.CatastropheCode)),6),''),'-9999'), -- LVL1_CAT_CD - varchar(50)
            '-9999', -- LVL2_CAT_CD - varchar(50)
            '-9999', -- LVL3_CAT_CD - varchar(50)
            'AUS', -- HNDL_BRANCH_CD - varchar(50)
            '-9999', -- ORGN_BRANCH_CD - varchar(50)
            '-9999', -- SBRGTN_CD - varchar(50)
            '-9999', -- DNL_REASON_CD - varchar(50)
            '-9999', -- ACTN_CD - varchar(50)
            ISNULL('INNO_'+LEFT(ClaimHandler,1)+'_'+LTRIM(RTRIM(SUBSTRING(ClaimHandler,CHARINDEX(' ', ClaimHandler)+1,20))),'-9999'), -- CLM_HNDLR_CD - varchar(50)
            ISNULL('INNO_'+LEFT(ClaimHandler,1)+'_'+LTRIM(RTRIM(SUBSTRING(ClaimHandler,CHARINDEX(' ', ClaimHandler)+1,20))),'-9999'), -- EMP_CLM_HNDLR_CD - varchar(50)
            '-9999', -- INTGRTD_OCC_CD - varchar(50)
            '-9999', -- NRTV_GRP_CD - varchar(50)
            '-9999', -- CLMT_CD - varchar(50)--TBC
            ISNULL(p.Company_brokerCode,'-9999') AS LOSS_BRKR_CD, -- LOSS_BRKR_CD - varchar(50)
            ISNULL(sp.policyHolderLocator,'-9999') AS ASSRD_CD, -- ASSRD_CD - varchar(200)
           ISNULL('INNO_'+LEFT(ce.userid,1)+'_'+LTRIM(RTRIM(SUBSTRING(ce.userid,CHARINDEX(' ', ce.userid)+1,20))),'-9999'), -- USR_LAST_UPDT_CD - varchar(50)
            'AUSTR', -- LOSS_AREA_CD - varchar(50)
            ISNULL(col.CodeValue,'-9999')AS  LOSS_CAUSE_CD ,
            '-9999', 
            '-9999', 
            '-9999', 
            '-9999' AS ADVICE_TYPE_QUALIFIER,  
            '-9999' AS DIARY_DUE_DT, --TBC
            '-9999' AS  DIARY_FREQ, 
            '-9999' AS DIARY_EMPLOYEE_NM,
            @source_key 
     FROM AW_SRC.socotra.claims AS C
		INNER JOIN  AW_SRC.socotra.policies sp
		ON sp.policyLocator = C.PolicyLocator
		LEFT JOIN #policy AS P
		ON P.policyLocator = sp.policyLocator
		LEFT JOIN #CLMENTRY ce ON C.claimLocator = ce.claimLocator
		LEFT JOIN #CLM_closed AS CC ON CC.ClaimNumber = C.ClaimNumber
		LEFT JOIN DM_DataStandard.dbo.STEADFAST_CauseOfLoss AS COL
			ON c.CauseofLoss = col.Description
			AND col.SourceID = 13
			AND COL.Active = 1
       WHERE NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
		;
    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;


