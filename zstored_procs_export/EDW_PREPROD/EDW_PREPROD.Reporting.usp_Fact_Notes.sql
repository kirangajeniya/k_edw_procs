-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Fact_Notes

CREATE PROCEDURE Reporting.usp_Fact_Notes (
    @refreshType                 AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- ===================================================
    -- Description: 
    --                 Fact_Notes
    -- ===================================================

    SET NOCOUNT ON;
    DECLARE 
        @cutOffDate AS DATE = '2999-01-01',
        @prevLoadDate AS DATE;

---------------------------------------------------------------
    -- STEP 1) Check and set run variables
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            IF @incrementalRelativePeriods = 0 SET @incrementalRelativePeriods = -1;     -- default current plus previous closed (GWP, Claims may trim down to 0 but not worth it here)
            SET @cutOffDate = (
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END) x
                WHERE GETDATE() <= DATEADD(DAY, 2, CloseDate) -- (+2 day buffer to clear monthend)
            );
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
            
    ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
        BEGIN
            SET @refreshType = 'Full refresh';
            SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
    
    ELSE
        BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
            RETURN
        END;
    ---------------------------------------------------------------
    
    -------------------------------------------
    -- STEP 2) Extract lists of UPDATES/INSERTS
    -------------------------------------------

    -- i) *UPDATES* (DELETE, INSERT) Existing NoteType_Attribute entries with any ca_hash changes
    --     *ONLY* applicable to incremental refresh
    DROP TABLE IF EXISTS #UWO_Fact_Notes_UPDATES;
    CREATE TABLE #UWO_Fact_Notes_UPDATES (Note_ID VARCHAR(30));
    
    IF @refreshType = 'Incremental'
    BEGIN
        INSERT INTO #UWO_Fact_Notes_UPDATES
        SELECT 
		notes.NOTE_ID
		FROM Reporting.DIM_Notes DN
		Inner Join [AW_SRC].[genius_cui].[NOTES] notes on DN.Note_Type_ID_Source = notes.NOTE_TYPE_ID
		INNER JOIN [AW_SRC].[genius_cui].[NOTES_TYPE] AS [NT] ON nt.NOTE_TYPE_ID=notes.note_type_id
		INNER JOIN AW_SRC.[genius].[ZKFADF00_ClaimMaster] cm ON cm.FAFANO = notes.CLAIM_MASTER_CODE
		INNER JOIN [AW_SRC].[genius].ZUMADF00_Master ZUMA ON cm.FAFANU = ZUMA.MAMANU AND cm.FAFASE = ZUMA.MAMASE
		Inner Join Reporting.Dim_Claim claim on claim.Claim_Master_Reference Collate Latin1_General_CI_AI = cm.FAFAMR
		--Order By NOTE_TYPE_ID

        WHERE EXISTS 
		( -- ca_hash changes (existing)
           SELECT 1
           FROM Reporting.Fact_Notes    ca
           WHERE ca.NOTE_ID = notes.NOTE_ID
            AND ca.ca_hash <> HASHBYTES('SHA2_256', CONCAT(
                notes.NOTE_ID,
				DN.Note_Type_ID,
				Claim.BE_ID, 
				LTRIM(RTRIM(ZUMA.MAPORF)),
				Cast(notes.CREATE_DATE_TS as datetime),
				Cast(notes.LAST_UPDATE_TS as Datetime),
				cast(notes.NOTE_BODY as varchar(4000)),
				Cast(notes.OVERVIEW as varchar(150))
            ))
        )
        
        -- OPTION (RECOMPILE);
        
        PRINT '  Fact Notes updates: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_IDs';
    END


    -----------

    -- ii) *INSERTS*     new Claims Note_Type_ID entries not present in Notes_Attributes *NEW entries, no delete*
    DROP TABLE IF EXISTS #UWO_Fact_Notes_INSERTS;
    CREATE TABLE #UWO_Fact_Notes_INSERTS (Note_ID VARCHAR(30));
    
    INSERT INTO #UWO_Fact_Notes_INSERTS 
    SELECT
	NOTE_ID
	From [AW_SRC].[genius_cui].[NOTES] Notes
	Inner Join Reporting.DIM_Notes DNotes on DNotes.Note_Type_ID_Source = Notes.NOTE_TYPE_ID
	INNER JOIN [AW_SRC].[genius_cui].[NOTES_TYPE] AS [NT] ON nt.NOTE_TYPE_ID = Notes.note_type_id
	INNER JOIN AW_SRC.[genius].[ZKFADF00_ClaimMaster] cm ON cm.FAFANO = notes.CLAIM_MASTER_CODE
	Where NOTE_ID not in 
		(
			Select NOTE_ID FROM Reporting.DIM_Notes DN
			Inner Join Reporting.Fact_Notes Fnotes on DN.Note_Type_ID = Fnotes.NOTE_TYPE_ID
		)
    OPTION (RECOMPILE) 
    PRINT '  NoteID new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_IDs';

    -----------
        
        
    BEGIN TRY
        BEGIN TRANSACTION;  

        ---------------------------------------------------------------
        -- STEP 3) DELETE / TRUNCATE records to be replaced
        ---------------------------------------------------------------
        IF @refreshType = 'Incremental'   -- list of Note_Type_IDs to be DELETED
            BEGIN
                DELETE FROM Reporting.Fact_Notes
                WHERE NOTE_ID IN ( SELECT Note_ID FROM #UWO_Fact_Notes_UPDATES )
                PRINT 'Incremental Note_IDs delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
            END
                
        ELSE IF @refreshType = 'Full refresh'
            BEGIN
                TRUNCATE TABLE Reporting.Fact_Notes 
                PRINT 'Full refresh. Truncate. Load all Notes from Note_Type_IDs' 
				
				INSERT INTO #UWO_Fact_Notes_INSERTS 
				SELECT 
				notes.NOTE_ID
				FROM Reporting.DIM_Notes DN
				Inner Join [AW_SRC].[genius_cui].[NOTES] notes on DN.Note_Type_ID_Source = notes.NOTE_TYPE_ID
				INNER JOIN [AW_SRC].[genius_cui].[NOTES_TYPE] AS [NT] ON nt.NOTE_TYPE_ID=notes.note_type_id
				INNER JOIN AW_SRC.[genius].[ZKFADF00_ClaimMaster] cm ON cm.FAFANO = notes.CLAIM_MASTER_CODE
				INNER JOIN [AW_SRC].[genius].ZUMADF00_Master ZUMA ON cm.FAFANU = ZUMA.MAMANU AND cm.FAFASE = ZUMA.MAMASE
				Inner Join Reporting.Dim_Claim claim on claim.Claim_Master_Reference Collate Latin1_General_CI_AI = cm.FAFAMR
				OPTION (RECOMPILE) 
				PRINT '  Note_Type new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_Type_IDs';

            END
        ---------------------------------------------------------------

        ---------------------------------------------------------------
        -- STEP 4) Main Build
        ---------------------------------------------------------------
        
				Insert Into Reporting.Fact_Notes
				(
				SORTKEY,
				NOTE_ID,
				NOTE_TYPE_ID	,				
				CLM_BE_ID		,
				PLCY_OID_OR_NBR	,
				SOURCE_CREATEDATE,
				SOURCE_UPDATEDATE,
				NOTE_BODY		,
				NOTE_OVERVIEW	,
				ca_hash
				)				

				SELECT 
				Row_Number() Over(Partition By Claim.BE_ID, DN.Note_Type_ID Order By Claim.BE_ID,notes.NOTE_ID,notes.CREATE_DATE_TS ) SORTKEY,
				notes.NOTE_ID,
				DN.Note_Type_ID,
				Claim.BE_ID, 
				LTRIM(RTRIM(ZUMA.MAPORF)) AS PolicyNumber,
				Cast(notes.CREATE_DATE_TS as datetime),
				Cast(notes.LAST_UPDATE_TS as Datetime),
				cast(notes.NOTE_BODY as varchar(4000)),
				Cast(notes.OVERVIEW as varchar(150)),
				HASHBYTES('SHA2_256', CONCAT(
						notes.NOTE_ID,
						DN.Note_Type_ID,
						Claim.BE_ID, 
						LTRIM(RTRIM(ZUMA.MAPORF)),
						Cast(notes.CREATE_DATE_TS as datetime),
						Cast(notes.LAST_UPDATE_TS as Datetime),
						cast(notes.NOTE_BODY as varchar(4000)),
						Cast(notes.OVERVIEW as varchar(150))
						))
				FROM Reporting.DIM_Notes DN
				Inner Join [AW_SRC].[genius_cui].[NOTES] notes on DN.Note_Type_ID_Source = notes.NOTE_TYPE_ID
				INNER JOIN [AW_SRC].[genius_cui].[NOTES_TYPE] AS [NT] ON nt.NOTE_TYPE_ID=notes.note_type_id
				INNER JOIN AW_SRC.[genius].[ZKFADF00_ClaimMaster] cm ON cm.FAFANO = notes.CLAIM_MASTER_CODE
				INNER JOIN [AW_SRC].[genius].ZUMADF00_Master ZUMA ON cm.FAFANU = ZUMA.MAMANU AND cm.FAFASE = ZUMA.MAMASE
				Inner Join Reporting.Dim_Claim claim on claim.Claim_Master_Reference Collate Latin1_General_CI_AI = cm.FAFAMR
				Where Notes.NOTE_ID in 
					( 
						Select NOTE_ID From #UWO_Fact_Notes_UPDATES
						Union All
						Select Note_Id From  #UWO_Fact_Notes_INSERTS
					  )
				Order By Claim.BE_ID, DN.Note_Type_ID
				;
                
            -- =============================================
            -- End of custom code
            -- =============================================


        PRINT FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';
        COMMIT TRANSACTION; 
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        THROW;
    END CATCH;


    -- Final tidy up CCI
    IF @refreshType = 'Full refresh'
		Begin
			ALTER INDEX NCI_PLCY_OID_OR_NBR ON Reporting.Fact_Notes REBUILD 
			ALTER INDEX NCI_FactNotes_NOTE_TYPE_ID ON Reporting.Fact_Notes REBUILD; 

		End
    ELSE
		Begin
			ALTER INDEX NCI_PLCY_OID_OR_NBR ON Reporting.Fact_Notes REORGANIZE
			ALTER INDEX NCI_FactNotes_NOTE_TYPE_ID ON Reporting.Fact_Notes REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD
		End
