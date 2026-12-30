// Copyright 2019 Google LLC & Bastiaan Konings
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

// written by bastiaan konings schuiling 2008 - 2015
// this work is public domain. the code is undocumented, scruffy, untested, and should generally not be used for anything important.
// i do not offer support, so don't ask. to be used for inspiration :)

#include "humancontroller.hpp"
#include <math.h>
#include <cmath>

#include "../../AIsupport/AIfunctions.hpp"

#include "../../../main.hpp"

HumanController::HumanController(Match *match, AIControlledKeyboard *hid)
    : PlayerController(match), hid(hid) {
  DO_VALIDATION;
  Reset();
}

unsigned long bola_dive_until = 0;  // Bola27: he has been told to dive, and until when it counts

bool HumanController::_KeeperSaves(PlayerCommandQueue &commandQueue, const MentalImage *mentalImage, bool stick) {
  goalieStrategy.CalculateIfBallIsBoundForGoal(this, mentalImage);
  Ball *ball = match->GetBall();
  float side = float(team->GetDynamicSide()), fast = ball->GetMovement().Get2D().GetLength();
  // how far to his side it will pass him
  Vector3 at = ball->Predict(0), go = ball->GetMovement();
  float to_him = std::fabs(go.coords[0]) > 0.5f ? (player->GetPosition().coords[0] - at.coords[0]) / go.coords[0] : 0.0f;
  float across = at.coords[1] + go.coords[1] * clamp(to_him, 0.0f, 1.5f) - player->GetPosition().coords[1];
  bool shot = goalieStrategy.IsBallBoundForGoal() && fast > 9.0f && go.coords[0] * side > 0.0f;
  dives = match->GetActualTime_ms() < bola_dive_until;
  goesWithIt = shot && stick && inputDirection.coords[1] * across > 0.0f;
  if (dives && shot && to_him > 0.0f) bola_dive_until = std::max(bola_dive_until, (unsigned long)(match->GetActualTime_ms() + 200));  // told while the shot is on its way, he means that shot, however long it takes to come
  if (dives) {
    if (shot && stick && std::fabs(across) > 0.8f && std::fabs(inputDirection.coords[1]) > 0.6f && inputDirection.coords[1] * across < 0.0f) dives = false;  // the wrong way
    else _KeeperDeflectCommand(commandQueue, false);
  } else {
    // without being asked he only picks up what rolls to him and blocks what is hit straight at him
    bool straight = std::fabs(across) < (goesWithIt ? 1.5f : 0.55f);  // leaning the right way he also reaches what goes a step past him
    if (!shot || straight) _KeeperDeflectCommand(commandQueue, !shot);
  }
  return shot;
}

HumanController::~HumanController() { DO_VALIDATION; }

void HumanController::SetPlayer(PlayerBase *player) {
  DO_VALIDATION;
  lastSwitchTime_ms = match->GetActualTime_ms();

  PlayerController::SetPlayer(player);
}

void HumanController::RequestCommand(PlayerCommandQueue &commandQueue) {
  DO_VALIDATION;
  auto _mentalImage = match->GetMentalImage(_mentalImageTime);
  CastPlayer()->SetDesiredTimeToBall_ms(0);

  _Preprocess(); // calculate some variables


  if (stepOver) {
    PlayerCommand command;
    command.desiredFunctionType = e_FunctionType_Movement;
    command.useDesiredMovement = true;
    command.desiredDirection = CastPlayer()->GetDirectionVec();
    command.desiredVelocityFloat = idleVelocity;
    command.useDesiredLookAt = true;
    command.desiredLookAt = CastPlayer()->GetPosition() + CastPlayer()->GetDirectionVec() * 10.0f;
    commandQueue.push_back(command);
    return;
  }

  if (seesImagined) {  // Bola27: he faces a penalty: on his toes until he dives (as in elizacontroller.cpp)
    _KeeperDeflectCommand(commandQueue, false);
    PlayerCommand command;
    command.desiredFunctionType = e_FunctionType_Movement;
    command.useDesiredMovement = true;
    command.desiredDirection = player->GetDirectionVec();
    command.desiredVelocityFloat = idleVelocity;
    command.useDesiredLookAt = true;
    command.desiredLookAt = Vector3(0, player->GetPosition().coords[1], 0);
    commandQueue.push_back(command);
    return;
  }

  // human input

  Vector3 rawInputDirection;
  float rawInputVelocityFloat = 0;
  _GetHidInput(rawInputDirection, rawInputVelocityFloat);
  _SetInput(rawInputDirection, rawInputVelocityFloat);


  // clear buffer?

  e_FunctionType functionType = CastPlayer()->GetCurrentFunctionType();
  if (actionMode == 2 &&
      (functionType == e_FunctionType_ShortPass ||
       functionType == e_FunctionType_LongPass ||
       functionType == e_FunctionType_HighPass ||
       functionType == e_FunctionType_Shot) &&
      !CastPlayer()->TouchPending()) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  if (actionMode == 1 &&
      (functionType == e_FunctionType_Sliding ||
       functionType == e_FunctionType_Interfere) &&
      !CastPlayer()->TouchPending()) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  // cancels

  // shot cancel
  if (actionMode == 2 && actionButton == e_ButtonFunction_Shot &&
      hid->GetButton(e_ButtonFunction_ShortPass) && !match->IsInSetPiece()) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  // high pass cancel
  if (actionMode == 2 && actionButton == e_ButtonFunction_HighPass &&
      hid->GetButton(e_ButtonFunction_ShortPass) && !match->IsInSetPiece()) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  // cancel action buffer
  if (actionMode == 2 && !match->IsInSetPiece() &&
      (actionBufferTime_ms > 2000 ||
       CastPlayer()->GetTimeNeededToGetToBall_ms() >
           CastPlayer()->GetTimeNeededToGetToBall_previous_ms() + 700 ||
       (CastPlayer()->GetCurrentFunctionType() == e_FunctionType_Interfere))) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  // cancel pressure and such
  if (actionMode == 1 && actionBufferTime_ms > 1000) {
    DO_VALIDATION;
    actionMode = 0;
    gauge_ms = 0;
    actionBufferTime_ms = 0;
  }

  // execute buffer?

  // Bola27: out of a goalkeeper's hands there are throws and punts, nothing else
  bool inHands = match->GetBallRetainer() == player && !match->IsInSetPiece();
  if (actionMode == 2 && inHands &&
      (actionButton == e_ButtonFunction_LongPass || actionButton == e_ButtonFunction_Shot)) actionButton = e_ButtonFunction_HighPass;

  if (actionMode == 2) {
    DO_VALIDATION;

    if (!hid->GetButton(actionButton) ||
        (hid->GetButton(actionButton) &&
         gauge_ms >
             500) ||  // allow anim to kick in before queue is complete (before
                      // button is released), it will usually touch ball after
                      // the remaining time anyway, so we still have time to add
                      // more power, yet still respond as fast as possible
        (!CastPlayer()->HasPossession() && !match->IsInSetPiece() &&
         actionBufferTime_ms > 0)) {
      DO_VALIDATION;

      int baseTime_ms = 60; // substract a little because we can't really press a button shorter than this
      float gaugeFactor = (gauge_ms - baseTime_ms) * (1.0f / float(1000 - baseTime_ms));
      gaugeFactor = clamp(gaugeFactor, 0.0f, 1.0f);

      // action button released!

      // force set piece methods
      if (match->IsInSetPiece() &&
          team->GetController()->GetPieceTaker() == player &&
          team->GetController()->GetSetPieceType() == e_GameMode_KickOff) {
        DO_VALIDATION;

        PlayerCommand command;

        command.desiredFunctionType = e_FunctionType_ShortPass;
        command.touchInfo.autoDirectionBias = 1.0f;
        command.touchInfo.autoPowerBias = 1.0f;
        command.touchInfo.inputDirection = player->GetDirectionVec(); // dud
        command.touchInfo.inputPower = 0.1f; // dud

        Vector3 desiredTargetPosition = player->GetPosition() + player->GetDirectionVec() * 1.0f;
        command.touchInfo.forcedTargetPlayer = AI_GetClosestPlayer(team, desiredTargetPosition, false, CastPlayer());

        AI_GetPass(CastPlayer(), command.desiredFunctionType, command.touchInfo.inputDirection, command.touchInfo.inputPower, command.touchInfo.autoDirectionBias, command.touchInfo.autoPowerBias, command.touchInfo.desiredDirection, command.touchInfo.desiredPower, command.touchInfo.targetPlayer, command.touchInfo.forcedTargetPlayer);

        commandQueue.push_back(command);

      } else if (actionButton == e_ButtonFunction_ShortPass) {
        DO_VALIDATION;

        PlayerCommand command;
        command.desiredFunctionType = e_FunctionType_ShortPass;
        command.useDesiredMovement = false;
        command.useDesiredLookAt = false;

        float inputPower = clamp(std::pow(gaugeFactor, 0.7f), 0.01f, 1.0f);
        command.touchInfo.inputDirection = inputDirection;
        command.touchInfo.inputPower = inputPower;
        command.touchInfo.autoDirectionBias = GetConfiguration()->GetReal("gameplay_shortpass_autodirection", _default_ShortPass_AutoDirection);
        command.touchInfo.autoPowerBias = GetConfiguration()->GetReal("gameplay_shortpass_autopower", _default_ShortPass_AutoPower);
        if (inHands) command.touchInfo.autoDirectionBias = command.touchInfo.autoPowerBias = 1.0f;  // Bola27: hands are surer than feet
        AI_GetPass(CastPlayer(), command.desiredFunctionType, command.touchInfo.inputDirection, command.touchInfo.inputPower, command.touchInfo.autoDirectionBias, command.touchInfo.autoPowerBias, command.touchInfo.desiredDirection, command.touchInfo.desiredPower, command.touchInfo.targetPlayer);

        commandQueue.push_back(command);

      } else if (actionButton == e_ButtonFunction_LongPass) {
        DO_VALIDATION;

        PlayerCommand command;
        command.desiredFunctionType = e_FunctionType_LongPass;
        command.useDesiredMovement = false;
        command.useDesiredLookAt = false;

        float inputPower = clamp(std::pow(gaugeFactor, 0.65f), 0.01f, 1.0f);
        command.touchInfo.inputDirection = inputDirection;
        command.touchInfo.inputPower = inputPower;
        command.touchInfo.autoDirectionBias = GetConfiguration()->GetReal("gameplay_throughpass_autodirection", _default_ThroughPass_AutoDirection);
        command.touchInfo.autoPowerBias = GetConfiguration()->GetReal("gameplay_throughpass_autopower", _default_ThroughPass_AutoPower);
        AI_GetPass(CastPlayer(), command.desiredFunctionType, command.touchInfo.inputDirection, command.touchInfo.inputPower, command.touchInfo.autoDirectionBias, command.touchInfo.autoPowerBias, command.touchInfo.desiredDirection, command.touchInfo.desiredPower, command.touchInfo.targetPlayer);

        commandQueue.push_back(command);

      } else if (actionButton == e_ButtonFunction_HighPass) {
        DO_VALIDATION;

        PlayerCommand command;
        command.desiredFunctionType = e_FunctionType_HighPass;
        command.useDesiredMovement = false;
        command.useDesiredLookAt = false;

        float inputPower = clamp(std::pow(gaugeFactor, 0.55f), 0.01f, 1.0f);
        command.touchInfo.inputDirection = inputDirection;
        command.touchInfo.inputPower = inputPower;
        command.touchInfo.autoDirectionBias = GetConfiguration()->GetReal("gameplay_highpass_autodirection", _default_HighPass_AutoDirection);
        command.touchInfo.autoPowerBias = GetConfiguration()->GetReal("gameplay_highpass_autopower", _default_HighPass_AutoPower);
        if (inHands) command.touchInfo.autoDirectionBias = command.touchInfo.autoPowerBias = 0.9f;  // Bola27: hands are surer than feet
        AI_GetPass(CastPlayer(), command.desiredFunctionType, command.touchInfo.inputDirection, command.touchInfo.inputPower, command.touchInfo.autoDirectionBias, command.touchInfo.autoPowerBias, command.touchInfo.desiredDirection, command.touchInfo.desiredPower, command.touchInfo.targetPlayer);

        commandQueue.push_back(command);

      } else if (actionButton == e_ButtonFunction_Shot) {
        DO_VALIDATION;

        PlayerCommand command;
        command.desiredFunctionType = e_FunctionType_Shot;
        command.useDesiredMovement = false;
        command.useDesiredLookAt = false;
        command.desiredVelocityFloat = inputVelocityFloat; // this is so we can use sprint/dribble buttons as shot modifiers
        command.touchInfo.inputDirection = inputDirection;
        command.touchInfo.autoDirectionBias = GetConfiguration()->GetReal("gameplay_shot_autodirection", _default_Shot_AutoDirection);
        command.touchInfo.autoDirectionBias = 1.0f;
        command.touchInfo.desiredDirection = AI_GetShotDirection(CastPlayer(), command.touchInfo.inputDirection, command.touchInfo.autoDirectionBias);
        command.touchInfo.desiredPower =
            clamp(std::pow(gaugeFactor, 0.6f), 0.01f, 1.0f);

        commandQueue.push_back(command);
      }
    }

  } else if (actionMode == 1) {
    DO_VALIDATION;

    if (hid->GetButton(actionButton)) {
      DO_VALIDATION;

      if (actionButton == e_ButtonFunction_Sliding) {
        DO_VALIDATION;

        PlayerCommand command;
        command.desiredFunctionType = e_FunctionType_Sliding;
        command.useDesiredMovement = true;
        command.desiredDirection = inputDirection;
        command.desiredVelocityFloat = inputVelocityFloat;
        command.useDesiredLookAt = true;
        command.desiredLookAt = CastPlayer()->GetPosition() + CastPlayer()->GetMovement() * 0.1f + command.desiredDirection * 10.0f;
        commandQueue.push_back(command);
      }

      if (actionButton == e_ButtonFunction_TeamPressure) {
        DO_VALIDATION;

        team->GetController()->ApplyTeamPressure();
      }

      if (actionButton == e_ButtonFunction_KeeperRush) {
        DO_VALIDATION;

        team->GetController()->ApplyKeeperRush();
      }

    } else {
      // action button released!
      actionMode = 0;
    }
  }

  // Bola27: the ball is in his hands. He turns to where he will play it and lets it go; until then he may walk with it.
  if (match->GetBallRetainer() == player && match->IsInPlay() && !match->IsInSetPiece()) {
    PlayerCommand command;
    command.desiredFunctionType = e_FunctionType_Movement;
    command.useDesiredMovement = true;
    bool walks = actionMode != 2 && inputVelocityFloat > idleDribbleSwitch;
    Vector3 out = Vector3(-team->GetDynamicSide(), 0, 0);
    if (!commandQueue.empty() && commandQueue.back().touchInfo.desiredDirection.GetLength() > 0.0f) out = commandQueue.back().touchInfo.desiredDirection.Get2D().GetNormalized(out);
    else if (inputVelocityFloat > idleDribbleSwitch) out = inputDirection;
    command.desiredDirection = out;
    command.desiredVelocityFloat = walks ? walkVelocity : idleVelocity;
    command.useDesiredLookAt = true;
    command.desiredLookAt = player->GetPosition() + out * 10.0f;
    commandQueue.push_back(command);
    return;
  }

  // set piece?
  if ((match->IsInSetPiece() &&
       team->GetController()->GetPieceTaker() == player &&
       (actionMode != 2 || (actionMode == 2 && hid->GetButton(actionButton)) ||
        match->GetBallRetainer() == player)) ||
      (match->IsInSetPiece() &&
       team->GetController()->GetPieceTaker() != player &&
       match->GetBallRetainer() == 0)) {
    DO_VALIDATION;
    _SetPieceCommand(commandQueue);
    //if (team->GetController()->GetPieceTaker() == player) printf("waiting to take set piece!\n");
    //if (team->GetController()->GetPieceTaker() != player) printf("waiting for teammate to take set piece!\n");
    return;
  }

  // delay direction input until we have chosen a steady direction.
  // this is because humans can only move an analog stick so fast, and we don't want requeues to happen mid-analogstick-movement.
  Vector3 inputDirectionSaveNonsteady = inputDirection;
  //SetGreenDebugPilon(player->GetPosition() + inputDirection * (inputVelocityFloat * 0.5f + 0.5f));
  inputDirection = steadyDirection;
  //SetBlueDebugPilon(player->GetPosition() + inputDirection * (inputVelocityFloat * 0.5f + 0.6f));

  // Bola27: the goalkeeper under the thumbs
  bool keeping = CastPlayer()->GetFormationEntry().role == e_PlayerRole_GK && match->IsInPlay() && !match->IsInSetPiece() &&
      match->GetBallRetainer() != player && actionMode != 2;
  bool onStick = inputVelocityFloat > idleDribbleSwitch, shotComing = false;
  if (keeping) shotComing = _KeeperSaves(commandQueue, _mentalImage, onStick);
  bool holdsAngle = keeping && !CastPlayer()->HasPossession();

  if (match->IsInPlay() && !match->IsInSetPiece() && !shotComing) {
    DO_VALIDATION;

    bool idleTurnToOpponentGoal = false;
    bool knockOn = false;
    if (hid->GetButton(e_ButtonFunction_Dribble)) idleTurnToOpponentGoal = true;
    if (hid->GetButton(e_ButtonFunction_Dribble) && hid->GetButton(e_ButtonFunction_Sprint)) knockOn = true;

    // special adapted input for ballcontrol and trap, when we have shoot/pass buffers
    Vector3 inputDirectionSave2 = inputDirection;
    float inputVelocitySave2 = inputVelocityFloat;
    if (actionMode == 2) {
      DO_VALIDATION;
      float dot = CastPlayer()->GetDirectionVec().GetDotProduct(inputDirection) * 0.5f + 0.5f;
      if (dot < 0) {
        DO_VALIDATION;
        dot = 0;
      }
      if (CastPlayer()->GetEnumVelocity() != e_Velocity_Idle) {
        DO_VALIDATION;
        inputDirection = (CastPlayer()->GetDirectionVec() * 1.0f + inputDirection * 0.0f).GetNormalized(inputDirection); // want inputdirection to be biggest, so we won't stubbornly fail to do 180s
      }
      dot = std::pow(dot, 1.5f);  // prefer braking, even on slight angles
      dot = dot * 0.8f + 0.2f;
      dot *= 0.9f; // else, <=walk-anims may never work (backheels and such)
      inputVelocityFloat = CastPlayer()->GetFloatVelocity() * dot;
    }

    // ball control?
    bool keepCurrentBodyDirection = false;
    // sidestep dribble disabled for now, too quirky: if (hid->GetButton(e_ButtonFunction_Dribble)) keepCurrentBodyDirection = true;
    _BallControlCommand(commandQueue, idleTurnToOpponentGoal, knockOn, true, keepCurrentBodyDirection);

    // trap?
    // Bola27: he kills a ball that comes at him with some speed before he sets off, unless Dash says to run onto it
    float asked = inputVelocityFloat;
    if (actionMode != 2 && !hid->GetButton(e_ButtonFunction_Sprint) && !CastPlayer()->HasPossession() &&
        (match->GetBall()->GetMovement() - player->GetMovement()).GetLength() > 6.0f) inputVelocityFloat = std::min(inputVelocityFloat, dribbleVelocity);
    _TrapCommand(commandQueue, idleTurnToOpponentGoal, knockOn);
    inputVelocityFloat = asked;
    // Bola27: no recorded touch takes the ball straight into the run he wants? Then kill it first, on foot, thigh or chest, and run after.
    if (actionMode != 2 && inputVelocityFloat > idleDribbleSwitch) {
      float wanted = inputVelocityFloat;
      Vector3 wantedDirection = inputDirection;
      inputVelocityFloat = dribbleVelocity;
      _TrapCommand(commandQueue, false, false);
      inputVelocityFloat = idleVelocity;
      inputDirection = player->GetDirectionVec();
      _TrapCommand(commandQueue, false, false);
      inputVelocityFloat = wanted;
      inputDirection = wantedDirection;
    }

    // reload original input
    if (actionMode == 2) {
      DO_VALIDATION;
      inputDirection = inputDirectionSave2;
      inputVelocityFloat = inputVelocitySave2;
    }

    // interfere?
    bool byAnyMeans = false;
    if (hid->GetButton(e_ButtonFunction_Pressure)) byAnyMeans = true;
    _InterfereCommand(commandQueue, byAnyMeans);
  }

  // movement
  bool forceMagnet = false;
  bool extraHaste = false;
  if (actionMode != 2 && hid->GetButton(e_ButtonFunction_Pressure)) {
    DO_VALIDATION;
    forceMagnet = true;
    extraHaste = true;
  }
  if (actionMode == 2) {
    DO_VALIDATION;
    forceMagnet = true;
    extraHaste = true;
  }
  // Bola27: the man a team mate's ball is played to goes to meet it, whatever the stick says; the stick is his again at the first touch.
  bool receiving = match->IsInPlay() && !match->IsInSetPiece() && actionMode != 1 &&
      match->GetBallRetainer() == 0 && !CastPlayer()->HasPossession() &&
      match->GetLastTouchTeamID() == team->GetID() && team->GetLastTouchPlayer() != 0 &&
      team->GetLastTouchPlayer() != player && !team->GetLastTouchPlayer()->HasPossession();
  Vector3 stick = inputDirection;
  float stickVelocity = inputVelocityFloat;
  bool rushing = holdsAngle && team->GetController()->GetEndApplyKeeperRush_ms() > match->GetActualTime_ms();
  if (rushing && match->GetBallRetainer() == 0 && (match->GetBall()->Predict(300).Get2D() - player->GetPosition()).GetLength() < 14.0f) forceMagnet = extraHaste = true;
  if (shotComing && !dives && !onStick) {  // set, on his toes: his feet do not make the save for him
    inputDirection = player->GetDirectionVec();
    inputVelocityFloat = idleVelocity;
    receiving = false;
  } else if (holdsAngle && (!onStick || dives || (shotComing && goesWithIt)) && !forceMagnet) {
    goalieStrategy.RequestInput(this, _mentalImage, inputDirection, inputVelocityFloat);
    receiving = false;
  }
  if (receiving) {
    DO_VALIDATION;
    // where he can first be waiting for it, and whether the way he is running already brings him there
    float best = 1000.0f;
    Vector3 meetAt;
    int meet_ms = 0;
    Vector3 here = player->GetPosition() + player->GetMovement() * 0.15f;
    for (int t = 0; t < (signed int)ballPredictionSize_ms - 10; t += 50) {
      Vector3 ball = match->GetBall()->Predict(t);
      if (ball.coords[2] > 1.9f || fabs(ball.coords[0]) > pitchHalfW || fabs(ball.coords[1]) > pitchHalfH) continue;
      float late = (ball.Get2D() - here).GetLength() / 6.5f + 0.2f - t * 0.001f;
      if (late < best) { best = late; meetAt = ball.Get2D(); meet_ms = t; }
      if (late <= 0.0f) break;
    }
    Vector3 way = meetAt - player->GetPosition();
    float ahead = player->GetMovement().GetDotProduct(way.GetNormalized(0));
    // the last strides and the touch itself stay with the engine, which matches them to a recorded touch
    receiving = best < 1.5f && meet_ms > 450 && (way.GetLength() > 1.2f ? ahead < way.GetLength() / (meet_ms * 0.001f) * 0.7f : player->GetMovement().GetLength() > 3.5f);
    if (receiving) {
      forceMagnet = way.GetLength() > 1.2f;
      extraHaste = true;
      inputDirection = way.GetNormalized(inputDirection);
      inputVelocityFloat = way.GetLength() > 1.2f ? sprintVelocity : idleVelocity;
    }
  }
  Vector3 inputDirectionHeld = inputDirection;
  float inputVelocityHeld = inputVelocityFloat;
  _MovementCommand(commandQueue, forceMagnet, extraHaste);
  inputDirection = stick;
  inputVelocityFloat = stickVelocity;

  if (commandQueue.size() > 0) {
    DO_VALIDATION;
    PlayerCommand &command = commandQueue.at(commandQueue.size() - 1);
    assert(command.desiredFunctionType == e_FunctionType_Movement); // make sure this is the movement command (is probably guaranteed, check out _MovementCommand)

    if (!match->GetUseMagnet()) {
      DO_VALIDATION;
      // no magnet
      command.desiredDirection = inputDirection;
      command.desiredVelocityFloat = inputVelocityFloat;
      if (command.desiredVelocityFloat < idleDribbleSwitch) command.desiredDirection = (_mentalImage->GetBallPrediction(500).Get2D() - player->GetPosition()).GetNormalized(inputDirection);
      //command.desiredLookAt = CastPlayer()->GetPosition() + inputDirection * 10;
      command.desiredLookAt = _mentalImage->GetBallPrediction(500).Get2D();
    }

    if (holdsAngle && !forceMagnet) {  // sideways and backwards with his eyes on the ball, never with his back to it
      command.desiredDirection = inputDirectionHeld;
      command.desiredVelocityFloat = inputVelocityHeld;
      command.useDesiredLookAt = true;
      command.desiredLookAt = match->GetBall()->Predict(100).Get2D();
    }

    // super cancel
    if (!receiving && match->IsInPlay() && !match->IsInSetPiece() &&
        hid->GetButton(e_ButtonFunction_Dribble) &&
        hid->GetButton(e_ButtonFunction_Sprint)) {
      DO_VALIDATION;
      if (!hasBestPossession) {
        DO_VALIDATION;
        command.desiredDirection = inputDirection;
        command.desiredVelocityFloat = inputVelocityFloat;
      }
    }
  }

  // reload original input
  inputDirection = inputDirectionSaveNonsteady;
}

void HumanController::Process() {
  DO_VALIDATION;

  // just doesn't work so well (fixes the 'humans can't change stick pos instantly' problem, but introduces too much lag). maybe revisit/update later
  bool enableSteadyDirectionSystem = false;

  PlayerController::Process();
  DO_VALIDATION;

  Vector3 currentDirection;
  float dud = 0.0f;
  _GetHidInput(currentDirection, dud);
  radian angle = fabs(currentDirection.GetAngle2D(previousDirection));
  previousDirection = currentDirection;
  DO_VALIDATION;

  // only set steadydirection if angle is small (= human probably reaching his intended direction)
  // or very large (= maybe the stick has been in deadzone space; humans can't move this fast)
  if (enableSteadyDirectionSystem) {
    DO_VALIDATION;
    if (angle < 0.01f * pi || angle > 0.65f * pi ||
        (match->GetActualTime_ms() - lastSteadyDirectionSnapshotTime_ms) >
            100) {
      DO_VALIDATION;
      steadyDirection = currentDirection;
      lastSteadyDirectionSnapshotTime_ms = match->GetActualTime_ms();
    }
  } else {
    DO_VALIDATION;
    steadyDirection = currentDirection;
    lastSteadyDirectionSnapshotTime_ms = match->GetActualTime_ms();
  }

  _CalculateSituation();

  // action?

  if (actionMode == 0 && (!match->IsInSetPiece() ||
                          team->GetController()->GetPieceTaker() == player)) {
    DO_VALIDATION;



    // what is the context: do we want defend buttons or pass/shot buttons?
    float possessionContext = possessionAmount - 1.0f;
    if (match->GetDesignatedPossessionPlayer() == player) {
      DO_VALIDATION;
      possessionContext = 1.0f; // new (keeper was allowed doing slidings before free kick sometimes lol, sign something was wrong)
    } else {
      // in situations where we aren't the designated player, we sometimes still want to do ball stuff, because we could try to extend our leg to pass, for example
      if (hid->GetButton(e_ButtonFunction_ShortPass)) possessionContext += 0.15f;
      if (hid->GetButton(e_ButtonFunction_LongPass)) possessionContext += 0.15f;
      if (hid->GetButton(e_ButtonFunction_Shot)) possessionContext += 0.15f;

      if (hid->GetButton(e_ButtonFunction_Pressure)) possessionContext -= 0.15f;
      if (hid->GetButton(e_ButtonFunction_Sliding)) possessionContext -= 0.15f;
      if (hid->GetButton(e_ButtonFunction_TeamPressure)) possessionContext -= 0.15f;

      if (match->GetBall()->Predict(0).coords[2] > 1.5f) possessionContext += 0.2f;
    }

    if (possessionContext < 0.0f) {
      DO_VALIDATION;
      bool allowPressure = true;
      bool allowSliding = true;
      bool allowTeamPressure = true;
      bool allowKeeperRush = true;

      if (match->IsInSetPiece()) {
        DO_VALIDATION;
        allowPressure = false;
        allowSliding = false;
        allowTeamPressure = false;
        allowKeeperRush = false;
      }

      if (hid->GetButton(e_ButtonFunction_Pressure) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_Pressure) &&
          allowPressure) {
        DO_VALIDATION;
        actionMode = 1;
        actionButton = e_ButtonFunction_Pressure;
      }

      if (hid->GetButton(e_ButtonFunction_Sliding) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_Sliding) &&
          allowSliding) {
        DO_VALIDATION;  // we don't want high passes to turn into slidings
        actionMode = 1;
        actionButton = e_ButtonFunction_Sliding;
      }

      if (hid->GetButton(e_ButtonFunction_TeamPressure) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_TeamPressure) &&
          allowTeamPressure) {
        DO_VALIDATION;
        actionMode = 1;
        actionButton = e_ButtonFunction_TeamPressure;
      }

      if (hid->GetButton(e_ButtonFunction_KeeperRush) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_KeeperRush) &&
          allowKeeperRush) {
        DO_VALIDATION;
        actionMode = 1;
        actionButton = e_ButtonFunction_KeeperRush;
      }

    } else {
      bool allowShortPass = true;
      bool allowLongPass = true;
      bool allowHighPass = true;
      bool allowShot = true;

      if (team->GetController()->GetPieceTaker() == player &&
          team->GetController()->GetSetPieceType() == e_GameMode_ThrowIn) {
        DO_VALIDATION;
        allowHighPass = false;
        allowShot = false;
      }

      if (hid->GetButton(e_ButtonFunction_ShortPass) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_ShortPass) &&
          allowShortPass) {
        DO_VALIDATION;
        actionMode = 2;
        actionButton = e_ButtonFunction_ShortPass;
      }

      if (hid->GetButton(e_ButtonFunction_LongPass) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_LongPass) &&
          allowLongPass) {
        DO_VALIDATION;
        actionMode = 2;
        actionButton = e_ButtonFunction_LongPass;
      }

      if (hid->GetButton(e_ButtonFunction_HighPass) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_HighPass) &&
          allowHighPass) {
        DO_VALIDATION;
        actionMode = 2;
        actionButton = e_ButtonFunction_HighPass;
      }

      if (hid->GetButton(e_ButtonFunction_Shot) &&
          !hid->GetPreviousButtonState(e_ButtonFunction_Shot) && allowShot) {
        DO_VALIDATION;
        actionMode = 2;
        actionButton = e_ButtonFunction_Shot;
      }
    }
  }

  if (actionMode == 2) {
    DO_VALIDATION;
    if (hid->GetButton(actionButton)) {
      DO_VALIDATION;
      gauge_ms += 10;
      gauge_ms = clamp(gauge_ms, 10, 1000);
      actionBufferTime_ms = 0;
    } else {
      // button released, stay in this actionMode until actionBufferTime_ms becomes too big
      actionBufferTime_ms += 10;
    }
  }

  if (hid->GetButton(e_ButtonFunction_Switch) && hasPossession) team->GetController()->ApplyAttackingRun();
}

Vector3 HumanController::GetDirection() {
  DO_VALIDATION;
  Vector3 direction = CastPlayer()->GetDirectionVec();
  return hid->GetDirection().GetNormalized(direction);
}

float HumanController::GetFloatVelocity() {
  DO_VALIDATION;
  Vector3 rawInputDirection;
  float rawInputVelocityFloat = 0;
  _GetHidInput(rawInputDirection, rawInputVelocityFloat);
  return rawInputVelocityFloat;
}

int HumanController::GetReactionTime_ms() {
  DO_VALIDATION;
  return IController::GetReactionTime_ms(); // already have human reaction time to contend with
}

void HumanController::Reset() {
  DO_VALIDATION;
  actionMode = 0;
  gauge_ms = 0;
  actionButton = e_ButtonFunction_ShortPass;
  actionBufferTime_ms = 0;

  lastSwitchTime_ms = -10000;
  lastSwitchTimeDuration_ms = 300;

  lastSteadyDirectionSnapshotTime_ms = 0;
  steadyDirection = Vector3(0, -1, 0);
  previousDirection = Vector3(0, -1, 0);

  fadingTeamPossessionAmount = 1.0;
  hid->ResetNotSticky();
}

void HumanController::_GetHidInput(Vector3 &rawInputDirection,
                                   float &rawInputVelocityFloat) {
  DO_VALIDATION;
  rawInputDirection = hid->GetDirection();
  if (CastPlayer()->GetPosition().coords[0] > pitchHalfW) {
    DO_VALIDATION;
    rawInputDirection.coords[0] = std::min(0.0f, rawInputDirection.coords[0]);
  }
  if (CastPlayer()->GetPosition().coords[0] < -pitchHalfW) {
    DO_VALIDATION;
    rawInputDirection.coords[0] = std::max(0.0f, rawInputDirection.coords[0]);
  }
  if (CastPlayer()->GetPosition().coords[1] > pitchHalfH) {
    DO_VALIDATION;
    rawInputDirection.coords[1] = std::min(0.0f, rawInputDirection.coords[1]);
  }
  if (CastPlayer()->GetPosition().coords[1] < -pitchHalfH) {
    DO_VALIDATION;
    rawInputDirection.coords[1] = std::max(0.0f, rawInputDirection.coords[1]);
  }
  if (rawInputDirection.GetLength() < analogStickDeadzone) {
    DO_VALIDATION;
    rawInputDirection = CastPlayer()->GetDirectionVec();
    rawInputVelocityFloat = idleVelocity;
  } else {
    DO_VALIDATION;
    if (hid->GetButton(e_ButtonFunction_Sprint)) rawInputVelocityFloat = sprintVelocity;
    else if (hid->GetButton(e_ButtonFunction_Dribble)) rawInputVelocityFloat = dribbleVelocity;
    else if (hid->GetButton(e_ButtonFunction_Switch) && match->GetDesignatedPossessionPlayer() == CastPlayer()) rawInputVelocityFloat = idleVelocity;
    else rawInputVelocityFloat = walkVelocity;
    assert(rawInputDirection.GetLength() > 0.001f);
    rawInputDirection.Normalize(); // hid should do this, but still
  }

  if (GetLastSwitchBias() > 0.0f) {
    DO_VALIDATION;
    float switchInfluence = 0.5f;
    float switchBias = std::pow(GetLastSwitchBias(), 0.7f);
    Vector3 currentMovement = player->GetDirectionVec() * player->GetFloatVelocity();
    Vector3 manualMovement = rawInputDirection * rawInputVelocityFloat;
    Vector3 resultMovement = currentMovement * switchBias * switchInfluence +
                             manualMovement * (1.0f - switchBias * switchInfluence);
    rawInputDirection = resultMovement.GetNormalized(rawInputDirection);
    rawInputVelocityFloat = resultMovement.GetLength();
  }
}
