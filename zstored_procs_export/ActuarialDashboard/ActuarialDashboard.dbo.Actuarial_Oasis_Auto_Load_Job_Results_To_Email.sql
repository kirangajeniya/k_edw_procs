-- Database: ActuarialDashboard
-- Schema: dbo
-- Procedure: Actuarial_Oasis_Auto_Load_Job_Results_To_Email



CREATE PROCEDURE dbo.Actuarial_Oasis_Auto_Load_Job_Results_To_Email
AS

SET NOCOUNT ON;
   

----------- VARIABLE DECLARATIONS -----------

DECLARE @ps_server VARCHAR(55) = @@SERVERNAME
DECLARE @vn_server_alias VARCHAR(55) = ''		-- holds the server alias name
DECLARE @vn_html_table  NVARCHAR(MAX)
DECLARE @vn_email_subject VARCHAR(MAX)						-- email subject heading
DECLARE @vn_email_recipients VARCHAR(MAX)	 = 'Oasis_load_notifications@awac.com'
DECLARE @vn_log_event VARCHAR(500)							-- holds detailed logging information
DECLARE @vd_todays_date VARCHAR(12)							-- todays date formatted 2011-06-01
DECLARE @rowcount INT
DECLARE @rowcount2 INT
DECLARE @run_time INT										-- holds the actual run time of a query to determine if email should be sent
DECLARE @vn_profile_name VARCHAR(25) = 'sqlmonitor-red'						-- change the alert profile based on server passed in

--SELECT * FROM etl.support.server_domains
SELECT @vn_server_alias = domain FROM etl.support.server_domain


      IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#FirstResultSet') )
        DROP TABLE #FirstResultSet;

-- Step #25: No join
--5K rows in dev, 0 in uat
SELECT DISTINCT FT.Policy_Key, FT.ActLOBFinProd, 
CASE WHEN Data IN ('GWP','NWP','GAC','NAC') THEN 'SELECT DIRECT_MSTR_PLCY_OID FROM EDW_PREPROD.dbo.VW_RS_DIRECT_UNDERWRITING'
WHEN Data IN ('GEP','NEP') THEN 'SELECT PolicySectionDetailCode,[Policy Number] FROM EARNINGS.dbo.TBL_EP_GP'
WHEN Data IN ('RC','OC','CC','CWP','GRL','GRI','GRD','GRA','GRS','GCR','GPL','GPI','GPD','GPA','GPS','NRL','NRI','NRD','NRA','NRS','NCR','NPL','NPI','NPD','NPA','NPS') THEN
'SELECT CLM_SECT_CD FROM EDW_PREPROD.dbo.MAP_CLM_EDW'
WHEN Data IN ('GIL','NIL') THEN 'SELECT PolicyNumber FROM IBNR.dbo.IBNR_History_Direct_Detail' END EDW_Location
, OT.Override_Policy_Key, OA.Override_ActLOBFinProd
INTO #FirstResultSet
FROM ActuarialDashboard.dbo.DI_OASIS_Facts FT
LEFT OUTER JOIN ActuarialDashboard.dbo.DI_OASIS_Facts_Override OT ON  FT.Policy_Key=OT.FT_Policy_Key
LEFT OUTER JOIN ActuarialDashboard.dbo.DI_OASIS_Facts_Override_ALFP OA ON COALESCE(OT.Override_Policy_Key,FT.Policy_Key)=OA.OT_Policy_Key AND FT.ActLOBFinProd=OA.FT_ActLOBFinProd
--LEFT OUTER JOIN ActuarialDashboard.dbo.DI_OASIS_Facts_Override_Claim CK ON COALESCE(OT.Override_Policy_Key,FT.Policy_Key)=CK.OT_Policy_Key AND COALESCE(OA.Override_ActLOBFinProd,FT.ActLOBFinProd)=CK.OT_ActLOBFinProd AND FT.Claim_Key=CK.FT_Claim_Key
LEFT OUTER JOIN ActuarialDashboard.dbo.DI_OASIS_Policy PT ON COALESCE(OT.Override_Policy_Key,FT.Policy_Key)=PT.BE_ID AND COALESCE(OA.Override_ActLOBFinProd,FT.ActLOBFinProd)=PT.ActLOBFinProd
WHERE PT.BE_ID IS NULL AND Data!='x'
--ORDER BY FT.Policy_Key, FT.ActLOBFinProd ASC;


      IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#SecondResultSet') )
        DROP TABLE #SecondResultSet;

-- Step #26: Mapping missing
--9 rows in uat
SELECT DISTINCT PT.Actuarial_LOB, PT.FINPRODGROUP, PT.AWW_Flag, PT.InsuranceSegment, PT.ActLOBFinProd, f.ReserveGroup, g.UWGroup
INTO #SecondResultSet
 FROM ActuarialDashboard.dbo.DI_OASIS_Policy PT
 LEFT JOIN ActuarialDashboard.dbo.DI_OASIS_Map_ReserveGroup f ON PT.ActLOBFinProd=f.ActLOBFinProd AND PT.InsuranceSegment=f.InsuranceSegment
 LEFT JOIN ActuarialDashboard.dbo.DI_OASIS_Map_ReserveGroupings g ON f.ReserveGroup=g.ReserveGroup AND f.InsuranceSegment=g.InsuranceSegment
 WHERE COALESCE(g.ReserveGroup,'x') NOT IN ('Venture Construction') AND g.UWGroup IS NULL OR PT.InsuranceSegment IS NULL
 GROUP BY PT.Actuarial_LOB, PT.FINPRODGROUP, PT.AWW_Flag, PT.InsuranceSegment, PT.ActLOBFinProd, f.ReserveGroup, g.UWGroup;
 

-- get todays date
SET @vd_todays_date = SUBSTRING(CONVERT(VARCHAR,GETDATE(),120),1,10);


 --SELECT TOP 100 * from #FirstResultSet ORDER BY Policy_Key, ActLOBFinProd ASC;
-- SELECT TOP 100 * from #SecondResultSet

 select @rowcount = count(*) from #FirstResultSet
 select @rowcount2 = count(*) from #SecondResultSet
 
 IF @rowcount >=1 
			BEGIN
  --if the first set of results is empty, say so in the email, ditto for second set
		
				-- create formatted table
				SET @vn_html_table =
				N'<H1> No JOIN: </H1>' +
				N'<table border="1" font size="1">' +
				N'<tr>
        <th>Policy_Key</th>
				<th>ActLOBFinProd</th>
				<th>EDW_Location</th>
				<th>Override_Policy_Key</th>
				<th>Override_ActLOBFinProd</th>' +
				CAST ( ( SELECT TOP 100 td = ISNULL(Policy_Key, 'N/A'),       '',
								td = ISNULL(ActLOBFinProd, 'N/A'),       '',
								td = ISNULL(EDW_Location, 'N/A'), '',
								td = ISNULL(Override_Policy_Key, 'N/A'),       ''  ,    
                td = ISNULL(Override_ActLOBFinProd, 'N/A')      
						  FROM #FirstResultSet
               ORDER BY Policy_Key, ActLOBFinProd ASC
								  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>'

END
ELSE
BEGIN
					SET @vn_html_table = N'<H1> No JOIN returned zero results. </H1>'
END


IF @rowcount2 >=1 
			BEGIN
SET @vn_html_table = @vn_html_table + '
			  
				<H1> Mapping missing: </H1>' +
				N'<table border="1" font size="1">' +
				N'<tr>
        <th>Actuarial_LOB</th>
				<th>FINPRODGROUP</th>
				<th>AWW_Flag</th>
				<th>InsuranceSegment</th>
        <th>ActLOBFinProd</th>
        <th>ReserveGroup</th>
				<th>UWGroup</th>' +
				CAST ( ( SELECT TOP 50 td = Actuarial_LOB,       '',
								td = ISNULL(FINPRODGROUP, 'N/A'),       '',
								td = ISNULL(AWW_Flag, 'N/A'),       ''  ,    
                td = ISNULL(InsuranceSegment, 'N/A'),       ''  ,    
                td = ISNULL(ActLOBFinProd, 'N/A'),       ''  ,    
                td = ISNULL(ReserveGroup, 'N/A'),       ''  ,    
                td = ISNULL(UWGroup, 'N/A')
						  FROM #SecondResultSet
               ORDER BY Actuarial_LOB, FINPRODGROUP, AWW_Flag, InsuranceSegment, ActLOBFinProd, ReserveGroup, UWGroup
								  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>			  ' 
END
ELSE
BEGIN
  SET @vn_html_table = @vn_html_table + N'<H1> Mapping missing returned zero results. </H1>'
END
		

-- send an email
SET @vn_email_subject = @vn_server_alias+ + '- OASIS'

EXEC msdb.dbo.sp_send_dbmail 
@recipients=@vn_email_recipients
,@profile_name = @vn_profile_name
,@subject = @vn_email_subject
,@body = @vn_html_table
,@body_format = 'HTML' ;	

     
                /*
                --this works in all environments
                		EXEC msdb.dbo.sp_send_dbmail 
								@recipients='Robert.McGonigle@awacservices.com'
								,@profile_name = 'sqlmonitor-red'
								,@subject = 'test'
								,@body = 'test R'
								,@body_format = 'HTML' ;      
                */                       
        																																
	--END

