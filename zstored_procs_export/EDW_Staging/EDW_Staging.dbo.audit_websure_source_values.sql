-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_websure_source_values



/*

--exec edw_staging.dbo.audit_websure_source_values

  SELECT am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
  , ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
  FROM edw_staging.dbo.audit_measure am
  LEFT JOIN edw_staging.dbo.audit_result ar
  ON am.measure_key = ar.measure_key
  AND ar.is_current = 1
  WHERE am.is_active = 1
  AND GetDate() BETWEEN start_datetime AND end_datetime
  AND am.measure_name LIKE 'websure%'
  ORDER BY am.measure_order

  --exec edw_staging.dbo.audit_websure
*/


CREATE PROCEDURE [dbo].[audit_websure_source_values]
AS
	/************************************************************************************************************************************************************
	**		Name:	dbo.audit_websure_source_values
	**		Desc:	This proc audits the websure transactions
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		???			???					Initial version.
    **      2023-08-17  ststeedman          SD-234950 Accounting Treatment Update - Websure - Cyber: Removed 'ARGO' from three IN clauses and WEBARGCYB elsewhere
        **              2024-02-01      B. Dej             SD-270955 Include new Scheme 692 (GM Commericial UKC)
	**
	************************************************************************************************************************************************************/

    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME = GETDATE(),
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vs_user_message VARCHAR(8000),
        @vs_user_message2 VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    --Audit values        

    -- Prem
    DECLARE @Premium MONEY = 0;
    DECLARE @Brokerage MONEY = 0;
    DECLARE @Commission MONEY = 0;

    -- Claims Measures
    DECLARE @GrossPaidClaim MONEY = 0;
    DECLARE @GrossReserve MONEY = 0;

    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults')
    )
        DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
    (
        measure_key INT NOT NULL,
        measure_name NVARCHAR(100) NOT NULL,
        known_variance MONEY NULL,
        edw_value MONEY NULL,
        src_value MONEY NULL,
        diff_between_edw_and_src MONEY NULL
    );

    BEGIN TRY

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

--SELECT * FROM EDW_Staging.dbo.audit_measure ORDER BY measure_order

        -- Look up the measure key.
        -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
        --test this for duplicate measures
        INSERT INTO #MeasureResults
        SELECT DISTINCT
            am.measure_key AS measure_key,
            am.measure_name AS measure_name,
            ISNULL(akv.known_variance, 0) AS known_variance,
            0.00 AS edw_value,
            0.00 AS src_value,
            0.00 AS diff_between_edw_and_src
        FROM dbo.audit_measure am
            LEFT JOIN dbo.audit_known_variance akv
                ON am.measure_key = akv.measure_key
                   AND GETDATE()
                   BETWEEN akv.start_datetime AND akv.end_datetime
                   AND akv.is_active = 1
        WHERE GETDATE()
              BETWEEN am.start_datetime AND am.end_datetime
              AND am.is_active = 1
              AND am.measure_name IN ( 'Websure Premium', 'Websure Brokerage',
                                       'Websure Commission', 'Websure Gross Loss ALAE Paid', 'Websure Gross Loss ALAE Reserves'
                                     );

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';

        --
        --  Audit values
        -- Direct Underwriting Amounts
        SELECT --p.PolicyCode,
		((ISNULL((NULLIF(p.CertificateNumber, '')), '-9999')) + '/' + ISNULL(CAST(p.PolicyCode AS  VARCHAR(10)), '-9999')) AS PolicyCode,
                        CASE i.IntermediaryID WHEN 'UWNET' THEN 'PRM' ELSE 'BRK' END AS RevenueCode ,
                  SUM(ISNULL(i.PremiumOCY, 0.0)) AS TransactionAmount,
                  SUM(ISNULL(i.IPTOCY, 0.0)) AS TaxAmount,
				  p.PolicyStatus
        INTO #uwAmounts
                FROM    aw_stg.websure.qryEDW_Policy p
                        JOIN aw_stg.websure.qryEDW_PremiumTransactions i ON p.PolicyCode = i.PolicyCode
                        JOIN aw_stg.websure.qryEDW_NLTransactions nlt ON i.PolicyCode = nlt.PolicyCode
                AND i.TransID = nlt.TransID
                AND i.AccountCode = nlt.AccountCode
                AND i.DepartmentCode = nlt.DepartmentCode
                --AND i.HandlerCode = nlt.HandlerCode
                JOIN AW_STG.websure.qryEDW_PolicyInsuredItem pii ON i.PolicyCode = pii.PolicyCode
AND i.InsuredID = pii.InsuredID
                WHERE   p.SchemeCode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
                --AND p.PolicyCode = 203713
                AND nlt.PostingDate >= '2017-12-16' --  we only want to count 2018/01 values
                --AND nlt.CancelsRef IS NULL
				--AND p.PolicyStatus IN ('OnRisk', 'Cancelled', 'VRI', 'Renewed', 'Lapsed', 'Quote')
				--AND p.PolicyCode NOT IN (225653)--uncompleted VRI policies
				AND p.CoverFrom  >= '2017-12-16' --  we only want to count 2018/01 values
				--AND nlt.DepartmentCode != 'GUL'

        --old
        --AND CASE WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE' ELSE nlt.DepartmentCode END = 'AWE'

        --proposed
        AND CASE
              WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'   -- NULL or GUL
              WHEN nlt.DepartmentCode = 'MAN' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- MAN
			  WHEN nlt.DepartmentCode = 'DUB' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- DUB
              ELSE nlt.DepartmentCode
            END IN ('AWE', 'MAN', 'DUB')

        --Add this line for Abbey split
        AND ((
                SUBSTRING(LEFT(pii.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', pii.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', pii.PremiumID) - 1) END) NOT IN ('CLE', 'CY')
                AND
                nlt.PostingDate < '2023-09-16'
            ) OR (
                SUBSTRING(LEFT(pii.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', pii.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', pii.PremiumID) - 1) END) NOT IN ('CLE')
                AND
                nlt.PostingDate >= '2023-09-16')
            )
        
        GROUP BY ((ISNULL((NULLIF(p.CertificateNumber, '')), '-9999')) + '/' + ISNULL(CAST(p.PolicyCode AS  VARCHAR(10)), '-9999')), CASE i.IntermediaryID WHEN 'UWNET' THEN 'PRM' ELSE 'BRK' END, p.PolicyStatus

--			   SELECT * FROM #uwAmounts where PolicyCode = 'AWCD00335/235003'
		--Although we include 'VRI' policies, we only want those that were previously complete, 
		--i.e in EDW already
		--DELETE FROM #uwAmounts
		----RIGHT JOIN
		--WHERE PolicyStatus IN ('VRI', 'Renewed', 'Lapsed')
		----AND CAST(PolicyCode AS varchar(10)) NOT IN (
		--AND PolicyCode COLLATE DATABASE_DEFAULT NOT IN (
		
		--SELECT DISTINCT POL.PLCY_CD
		----SUBSTRING(POL.PLCY_CD, ((CHARINDEX('/', POL.PLCY_CD)) + 1), (LEN(POL.PLCY_CD)))

  --      FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU WITH ( NOLOCK )
  --      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID
		--		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSU.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
  --      WHERE   RSU.source_key = 11) 
		----AND POL.PLCY_CD IN ('225653', '231253')


        SELECT  @Premium = SUM(TransactionAmount) FROM #uwAmounts WHERE RevenueCode = 'PRM'
        SELECT  @Brokerage = SUM(TransactionAmount) FROM #uwAmounts WHERE RevenueCode = 'BRK'
        SELECT  @Commission = SUM(TransactionAmount) FROM #uwAmounts WHERE RevenueCode = 'Commission'

        SELECT  @Premium = @Premium + @Brokerage --gross premium
        SELECT  @Brokerage = (@Brokerage * -1)  -- make -ve

        -- Claims source views
        SELECT
          @GrossPaidClaim = SUM(ISNULL(i.AmountOCY, 0.0)) ,
          @GrossReserve = SUM(ISNULL(i.ReserveChangeOCY, 0.0)) 
        FROM    AW_STG.websure.tblClaim p
                JOIN AW_STG.websure.qryEDW_ClaimTransactions i ON p.PolicyID = i.PolicyCode
                AND p.ClaimID = i.ClaimCode
                JOIN AW_STG.websure.qryEDW_Policy pol ON pol.PolicyCode = i.PolicyCode
				--JOIN aw_stg.websure.qryEDW_PremiumTransactions pt ON pol.PolicyCode = pt.PolicyCode
    --            JOIN aw_stg.websure.qryEDW_NLTransactions nlt ON pt.PolicyCode = nlt.PolicyCode
        WHERE   pol.SchemeCode IN (612, 672, 692)  -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
        AND		i.TransRef IS NOT NULL  -- we are only interested in actioned claims
        AND		pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        --putting in a work around for claim 1319533 so it doesn't cause an audit
        --issue, the claim is already in EDW and is valid, but an outlier...
        AND CASE WHEN p.ClaimID = 1319533 THEN p.CoverFrom ELSE p.LossDate END BETWEEN p.CoverFrom AND p.CoverTo  -- new
        -- Write the values stored in variables to our temporary table in preparation to write to the audit results table


        UPDATE #MeasureResults
        SET src_value = @Premium
        WHERE measure_name = 'Websure Premium';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@Brokerage, 0.00)
        WHERE measure_name = 'Websure Brokerage';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@Commission, 0.00)
        WHERE measure_name = 'Websure Commission';

        -- Claims
        UPDATE #MeasureResults
        SET src_value = ISNULL(@GrossPaidClaim, 0.00)
        WHERE measure_name = 'Websure Gross Loss ALAE Paid';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@GrossReserve, 0.00)
        WHERE measure_name = 'Websure Gross Loss ALAE Reserves';

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';

        --Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
        -- and the new values inserted as part of the same task.
        BEGIN TRANSACTION;

        --SELECT * FROM #MeasureResults

        --mark any old results for these measures as expired
        UPDATE ar
        SET ar.is_current = 0
        --SELECT ar.is_current
        FROM dbo.audit_result ar
            JOIN #MeasureResults mr
                ON ar.measure_key = mr.measure_key
        WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
        (
            measure_key,
            audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            is_current
        )
        SELECT DISTINCT
            measure_key,
            GETDATE() AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;

        /*	UPDATE 
		EDW_PREPROD.edw2.build_control 
	SET 
		control_value_date=GETDATE() 
	WHERE 
		control_name='premium_last_source_extract_date' */

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message2,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
