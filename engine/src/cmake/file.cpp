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

// Bola27: the phone keeps game data inside the app, so files are read from one bundle held in memory (see bridge/match_api.cpp).
#include "file.h"

std::map<std::string, std::string>& DataBundle() {
  static std::map<std::string, std::string> files;
  return files;
}

static std::string Key(std::string name) {
  size_t at = name.find("media/");
  return at == std::string::npos ? name : name.substr(at);
}

std::string GetFile(const std::string& fileName) {
  auto found = DataBundle().find(Key(fileName));
  return found == DataBundle().end() ? std::string() : found->second;
}

void GetFiles(std::string path, const std::string& extension, std::vector<std::string>& files) {
  std::string start = Key(path) + "/", end = "." + extension;
  for (auto& f : DataBundle())
    if (f.first.compare(0, start.size(), start) == 0 && f.first.size() > end.size() &&
        f.first.compare(f.first.size() - end.size(), end.size(), end) == 0)
      files.push_back(f.first);
}
