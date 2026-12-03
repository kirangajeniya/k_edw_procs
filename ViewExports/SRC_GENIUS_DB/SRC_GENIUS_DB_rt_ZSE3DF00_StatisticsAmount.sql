
CREATE VIEW rt.ZSE3DF00_StatisticsAmount
AS

/*****************************************************************************
**		Name:	rt.ZSE3DF00_StatisticsAmount.sql
**		Desc:	This script creates the rt.ZSE3DF00_StatisticsAmount view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		01/04/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 1851. INC0257435, CCB #6085.
******************************************************************************/
  SELECT 
	     E3E3F2
      ,E3E3F3
      ,E3E3F4
      ,E3E3F5
      ,E3E3F6
      ,E3E3F7
      ,E3E3F8
      ,E3E0CD
      ,E3E2CD
      ,E3E3CD
      ,E3E6CD
      ,E3SPSP
      ,E3E4CD
      ,E3E3TG
      ,E3E3A1
      ,E3E3A2
      ,E3E3A3
      ,E3GPMT
      ,E3SPPN
      ,E3AMCD
      ,E3E3SF
      ,E3E3F1 FROM AW_SRC.genius.ZSE3DF00_StatisticsAmount (NOLOCK) WHERE deleted_from_source IS NULL


