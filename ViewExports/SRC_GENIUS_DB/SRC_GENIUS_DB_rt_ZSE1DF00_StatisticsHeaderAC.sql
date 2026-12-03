
CREATE VIEW rt.ZSE1DF00_StatisticsHeaderAC
AS

/*****************************************************************************
**		Name:	rt.ZSE3DF00_StatisticsAmount.sql
**		Desc:	This script creates the rt.ZSE1DF00_StatisticsHeaderAC view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		01/04/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 1851. INC0257435, CCB #6085.
******************************************************************************/
  SELECT 
	     E1E0CD
      ,E1E1X1
      ,E1E1X2
      ,E1E1D1
      ,E1E1D2
      ,E1E1D3
      ,E1QTIN
      ,E1DUDT
      ,E1E1V1
      ,E1JBUS
      ,E1E1O1
      ,E1E1O2
      ,E1E1PS
      ,E1E1DS
      ,E1E1F3
      ,E1E1F4
      ,E1E1F5
      ,E1E1F6
      ,E1E1F7
      ,E1E1F8
      ,E1E1FA
      ,E1E1FB
      ,E1E1FC
      ,E1E1FD
      ,E1E1F1
      ,E1E1F2 FROM AW_SRC.genius.ZSE1DF00_StatisticsHeaderAC (NOLOCK) WHERE deleted_from_source IS NULL


