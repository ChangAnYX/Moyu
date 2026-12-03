#pragma once

#include <QString>

class AppController;
class QGuiApplication;
class QQmlApplicationEngine;

void runUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                AppController &controller, const QString &outputDirectory,
                int &exitCode);
void runWelcomeUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                       AppController &controller, const QString &outputDirectory,
                       int &exitCode);
void runWelcomeRapidOpenSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                              AppController &controller, int &exitCode);
void runStoryUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                     AppController &controller, const QString &outputDirectory,
                     int &exitCode);
bool runModelSmoke(AppController &controller);
void runNavigationSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                        AppController &controller, int &exitCode, bool waitForWarmup);
void runCharacterSwitchSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                            AppController &controller, int &exitCode);
void runPerformanceBaseline(QGuiApplication &app, QQmlApplicationEngine &engine,
                            AppController &controller, int &exitCode);
