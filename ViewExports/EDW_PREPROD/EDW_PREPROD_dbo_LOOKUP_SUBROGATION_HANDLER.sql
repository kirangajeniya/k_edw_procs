




CREATE VIEW [dbo].[LOOKUP_SUBROGATION_HANDLER]
AS 

 /*****************************************************************************
  **        Name:  dbo.LOOKUP_SUBROGATION_HANDLER
  **        Desc:	
  **
  **        Date:       Author:            Description:
  **        ----------	-----------------  ---------------------------------------
  **        02/22/2024  Sonal Pathak	   SD-238223 - Initial
  ******************************************************************************/

	SELECT DISTINCT s1.FAFAMR COLLATE DATABASE_DEFAULT AS ClaimNumber, ni.NINACD COLLATE DATABASE_DEFAULT AS HandlerCode, nm.NANANM COLLATE DATABASE_DEFAULT AS HandlerName
	FROM src_genius_db.dbo.ZKFADF00_ClaimMaster s1 
	INNER JOIN src_genius_db.dbo.ZUNIDF00_NameInvolvement AS ni
	ON s1.FAFANO = ni.NIFANO
	INNER JOIN src_genius_db.dbo.ZNNADF00_Name AS nm
	ON ni.NINACD = nm.NANACD
	WHERE ni.NINUCD ='SBH'

